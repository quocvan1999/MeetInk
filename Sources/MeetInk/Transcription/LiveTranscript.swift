import Observation

/// What has been heard so far in the meeting being recorded. A preview: the saved transcript comes from the
/// more accurate pass over the finished files.
@MainActor
@Observable
final class LiveTranscript {
    private var committed: [Segment.Speaker: [Word]] = [:]
    /// Words that may still change.
    private(set) var partial: [Segment.Speaker: String] = [:]
    private(set) var segments: [Segment] = []

    func apply(_ update: LiveUpdate, speaker: Segment.Speaker) {
        partial[speaker] = update.partial.map { ($0.join == true ? "" : " ") + $0.text }.joined()
            .trimmingCharacters(in: .whitespaces)
        guard !update.committed.isEmpty else { return }
        committed[speaker, default: []] += update.committed
        let others = committed[.others] ?? []
        let mine = removeEcho(committed[.me] ?? [], others: others)
        segments = (makeSegments(mine, recordingID: 0, speaker: .me)
            + makeSegments(others, recordingID: 0, speaker: .others))
            .sorted { $0.start < $1.start }
        // Stable ids: a line keeps its identity when another one lands before it.
        for index in segments.indices {
            segments[index].id = Int64(segments[index].start * 100) * 2 + (segments[index].speaker == .me ? 0 : 1)
        }
    }
}
