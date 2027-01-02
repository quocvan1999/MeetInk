import AVFoundation
import CTinyASR

/// TinyASR's whole-file pass with the bundled Vietnamese model. Runs one transcription at a time.
actor TinyASREngine: TranscriptionEngine {
    struct Failure: LocalizedError {
        let reason: String

        var errorDescription: String? { "Không chép lời được: \(reason)" }
    }

    /// Twice the library's default of 1.5, which missed more terms on simulated meetings.
    private static let vocabularyBias: Float = 3

    private let modelDirectory: URL
    private var models: OpaquePointer?

    init(modelDirectory: URL) {
        self.modelDirectory = modelDirectory
    }

    func liveSession(vocabulary: String) async throws -> any LiveSession {
        var message = [CChar](repeating: 0, count: 512)
        guard let session = tinyasr_session_new(try loadedModels(), "vi", nil, 0, 0, &message, message.count) else {
            throw Failure(reason: Self.string(message))
        }
        let terms = contextTerms(vocabulary)
        if !terms.isEmpty {
            tinyasr_session_set_context(session, terms, nil, nil, Self.vocabularyBias)
        }
        return TinyASRLiveSession(session)
    }

    func transcribe(_ url: URL, vocabulary: String, progress: @Sendable (Double) -> Void) async throws -> [Word] {
        let models = try loadedModels()
        let audio = try AVAudioFile(forReading: url)
        var message = [CChar](repeating: 0, count: 512)
        guard let session = tinyasr_file_new(models, "vi", 0, &message, message.count) else {
            throw Failure(reason: Self.string(message))
        }
        defer { tinyasr_file_free(session) }
        let terms = contextTerms(vocabulary)
        if !terms.isEmpty {
            tinyasr_file_set_context(session, terms, nil, nil, Self.vocabularyBias)
        }

        var words: [Word] = []
        func drain() throws {
            while let json = tinyasr_file_next(session) {
                words += try JSONDecoder().decode([Word].self, from: Data(String(cString: json).utf8))
            }
        }

        let chunk = AVAudioFrameCount(AudioFiles.sampleRate * 10)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: audio.processingFormat, frameCapacity: chunk) else {
            throw Failure(reason: "không đủ bộ nhớ")
        }
        while audio.framePosition < audio.length {
            try Task.checkCancellation()
            try audio.read(into: buffer)
            guard buffer.frameLength > 0, let samples = buffer.floatChannelData?[0] else { break }
            tinyasr_file_push(session, samples, Int(buffer.frameLength))
            try drain()
            progress(Double(audio.framePosition) / Double(audio.length))
            // Lets a recording that starts now get its live sessions without waiting for the whole file.
            await Task.yield()
        }
        tinyasr_file_finish(session)
        try drain()
        return words
    }

    private func loadedModels() throws -> OpaquePointer {
        if let models { return models }
        var message = [CChar](repeating: 0, count: 512)
        guard let loaded = tinyasr_load_file(
            modelDirectory.appending(path: "vi.tzf").path,
            modelDirectory.appending(path: "silero_vad.onnx").path,
            &message, message.count)
        else { throw Failure(reason: Self.string(message)) }
        var cores: Int32 = 0
        var size = MemoryLayout<Int32>.size
        if sysctlbyname("hw.perflevel0.physicalcpu", &cores, &size, nil, 0) == 0 {
            tinyasr_set_threads(loaded, UInt32(cores))
        }
        models = loaded
        return loaded
    }

    private static func string(_ message: [CChar]) -> String {
        String(decoding: message.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self)
    }
}
