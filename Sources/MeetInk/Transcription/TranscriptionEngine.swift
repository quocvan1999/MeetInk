import Foundation

struct Word: Decodable, Sendable {
    let text: String
    let start: Double
    let end: Double
    /// True when written without a space before it.
    let join: Bool?
}

struct LiveUpdate: Sendable {
    /// New words that will not change any more.
    var committed: [Word] = []
    /// The words after them, replacing the previous partial ones.
    var partial: [Word] = []
}

/// Recognition of audio as it arrives. Not thread safe: one caller at a time.
protocol LiveSession: AnyObject, Sendable {
    /// Takes 16 kHz mono samples. Nil when nothing changed.
    func push(_ samples: [Float]) -> LiveUpdate?
}

protocol TranscriptionEngine: Sendable {
    func liveSession(vocabulary: String) async throws -> any LiveSession

    /// Transcribes a 16 kHz mono audio file, favoring the words of `vocabulary`. `progress` goes from 0 to 1.
    func transcribe(_ url: URL, vocabulary: String, progress: @Sendable (Double) -> Void) async throws -> [Word]
}
