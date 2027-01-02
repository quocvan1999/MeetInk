import Foundation

struct Word: Decodable, Sendable {
    let text: String
    let start: Double
    let end: Double
    /// True when written without a space before it.
    let join: Bool?
}

protocol TranscriptionEngine: Sendable {
    /// Transcribes a 16 kHz mono audio file, favoring the words of `vocabulary`. `progress` goes from 0 to 1.
    func transcribe(_ url: URL, vocabulary: String, progress: @Sendable (Double) -> Void) async throws -> [Word]
}
