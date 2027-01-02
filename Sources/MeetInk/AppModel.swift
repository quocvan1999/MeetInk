import Foundation
import Observation

@MainActor
@Observable
final class AppModel {
    private(set) var recordings: [Recording] = []
    private(set) var segments: [Segment] = []
    /// The recording being captured right now.
    private(set) var active: Recording?
    private(set) var isStarting = false
    private(set) var live = LiveTranscript()
    private(set) var progress = 0.0
    var errorMessage: String?
    var isImporterShown = false
    var searchText = "" {
        didSet { reload() }
    }
    var selectedID: Int64? {
        didSet { select() }
    }

    let player = Player()

    @ObservationIgnored private let store: Store
    @ObservationIgnored private let engine: any TranscriptionEngine
    @ObservationIgnored private let recorder = Recorder()
    @ObservationIgnored private var worker: Task<Void, Never>?
    @ObservationIgnored private var transcribing: (id: Int64, task: Task<[Segment], Error>)?

    init(store: Store, engine: any TranscriptionEngine) {
        self.store = store
        self.engine = engine
        attempt { try store.recoverInterrupted() }
        recorder.onFailure = { [weak self] error in self?.errorMessage = error.localizedDescription }
        reload()
        processQueue()
    }

    var selected: Recording? {
        recordings.first { $0.id == selectedID }
    }

    // MARK: Recording

    func toggleRecording() {
        if let active {
            finishRecording(active)
        } else if !isStarting {
            startRecording()
        }
    }

    private func startRecording() {
        isStarting = true
        Task {
            defer { isStarting = false }
            var created: Recording?
            do {
                let recording = try store.create(
                    title: "Cuộc họp \(Date.now.formatted(date: .abbreviated, time: .shortened))",
                    source: .recorded, status: .recording)
                created = recording
                let tracks = await liveTracks()
                try await recorder.start(in: store.directory(of: recording)) { speaker, samples in
                    tracks[speaker]?.feed(samples)
                }
                active = recording
                reload()
                selectedID = recording.id
            } catch {
                if let created { try? store.delete(created) }
                errorMessage = error.localizedDescription
                reload()
            }
        }
    }

    /// Empty when live recognition cannot start; the recording goes on without it.
    private func liveTracks() async -> [Segment.Speaker: LiveTrack] {
        live = LiveTranscript()
        let vocabulary = UserDefaults.standard.string(forKey: "vocabulary") ?? ""
        var tracks: [Segment.Speaker: LiveTrack] = [:]
        do {
            for speaker in [Segment.Speaker.me, .others] {
                let session = try await engine.liveSession(vocabulary: vocabulary)
                tracks[speaker] = LiveTrack(session: session) { [live] update in
                    live.apply(update, speaker: speaker)
                }
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        return tracks
    }

    private func finishRecording(_ recording: Recording) {
        if let error = recorder.stop() { errorMessage = error.localizedDescription }
        active = nil
        let duration = store.tracks(of: recording).map { AudioFiles.duration(of: $0.url) }.max() ?? 0
        attempt { try markQueued(recording, duration: duration) }
        reload()
        if selectedID == recording.id { select() }
        processQueue()
    }

    // MARK: Import

    func importFiles(_ urls: [URL]) {
        for url in urls {
            Task { await importFile(url) }
        }
    }

    private func importFile(_ url: URL) async {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        var created: Recording?
        do {
            // Stays "recording" until converted, so the queue does not pick up a half-written file.
            let recording = try store.create(
                title: url.deletingPathExtension().lastPathComponent, source: .imported, status: .recording)
            created = recording
            reload()
            let destination = store.directory(of: recording).appending(path: AudioFiles.imported)
            try await Task.detached(priority: .userInitiated) {
                try await AudioImporter.convert(url, to: destination)
            }.value
            try markQueued(recording, duration: AudioFiles.duration(of: destination))
            reload()
            selectedID = recording.id
            processQueue()
        } catch {
            if let created { try? store.delete(created) }
            errorMessage = "\(url.lastPathComponent): \(error.localizedDescription)"
            reload()
        }
    }

    /// Updates the stored row, which may have been renamed since `recording` was read.
    private func markQueued(_ recording: Recording, duration: Double) throws {
        guard let id = recording.id, var latest = try store.recording(id) else { return }
        latest.duration = duration
        latest.status = .queued
        try store.update(latest)
    }

    // MARK: Editing

    func rename(_ recording: Recording, to title: String) {
        let title = title.trimmingCharacters(in: .whitespaces)
        guard !title.isEmpty, var current = recordings.first(where: { $0.id == recording.id }) else { return }
        current.title = title
        attempt { try store.update(current) }
        reload()
    }

    func delete(_ recording: Recording) {
        if transcribing?.id == recording.id { transcribing?.task.cancel() }
        if selectedID == recording.id { selectedID = nil }
        attempt { try store.delete(recording) }
        reload()
    }

    func transcribeAgain(_ recording: Recording) {
        var queued = recording
        queued.status = .queued
        queued.errorMessage = nil
        attempt { try store.update(queued) }
        reload()
        processQueue()
    }

    // MARK: Queue

    private func processQueue() {
        guard worker == nil else { return }
        worker = Task {
            defer { worker = nil }
            do {
                while let next = try store.nextQueued(), await transcribe(next) {}
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    /// Returns false when the result could not be saved, which stops the queue instead of retrying forever.
    private func transcribe(_ recording: Recording) async -> Bool {
        guard let id = recording.id else { return false }
        do {
            var current = recording
            current.status = .transcribing
            current.errorMessage = nil
            try store.update(current)
            progress = 0
            reload()

            let tracks = store.tracks(of: current)
            current.duration = tracks.map { AudioFiles.duration(of: $0.url) }.max() ?? 0
            try store.update(current)
            reload()
            let report: @Sendable (Double) -> Void = { [weak self] total in
                Task { @MainActor in self?.progress = total }
            }
            let vocabulary = UserDefaults.standard.string(forKey: "vocabulary") ?? ""
            let task = Task { [engine] in
                var words: [[Word]] = []
                for (index, track) in tracks.enumerated() {
                    words.append(try await engine.transcribe(track.url, vocabulary: vocabulary) { fraction in
                        report((Double(index) + fraction) / Double(tracks.count))
                    })
                }
                if let mine = tracks.firstIndex(where: { $0.speaker == .me }),
                    let others = tracks.firstIndex(where: { $0.speaker == .others }) {
                    words[mine] = removeEcho(words[mine], others: words[others])
                }
                return zip(words, tracks)
                    .flatMap { makeSegments($0, recordingID: id, speaker: $1.speaker) }
                    .sorted { $0.start < $1.start }
            }
            transcribing = (id, task)
            defer { transcribing = nil }

            let result = await task.result
            // The user may have renamed or deleted it meanwhile.
            guard var latest = try store.recording(id) else { return true }
            switch result {
            case .success(let segments):
                try store.replaceSegments(of: id, with: segments)
                latest.status = .done
            case .failure(let error):
                latest.status = .failed
                latest.errorMessage = error.localizedDescription
            }
            try store.update(latest)
            reload()
            if selectedID == id { loadSegments() }
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: State

    private func reload() {
        attempt { recordings = try store.recordings(matching: searchText) }
    }

    private func select() {
        if let selected, selected.id != active?.id {
            player.load(store.tracks(of: selected).map(\.url))
        } else {
            player.load([])
        }
        loadSegments()
    }

    private func loadSegments() {
        segments = []
        guard let selectedID else { return }
        attempt { segments = try store.segments(of: selectedID) }
    }

    private func attempt(_ work: () throws -> Void) {
        do { try work() } catch { errorMessage = error.localizedDescription }
    }
}
