import Foundation

/// The vocabulary box (one term per line, or comma separated) as the text the engine is biased with.
func contextTerms(_ vocabulary: String) -> String {
    vocabulary
        .split(whereSeparator: { $0.isNewline || $0 == "," })
        .map { $0.trimmingCharacters(in: .whitespaces) }
        .filter { !$0.isEmpty }
        .joined(separator: ", ")
}
