import Foundation

/// Drops from the microphone words the other side's voice that leaked in through the speakers: runs of at least
/// `run` words that the system track also has at the same time. Shorter matches are kept, as both may say "vâng ạ".
func removeEcho(_ mine: [Word], others: [Word], run: Int = 3) -> [Word] {
    func key(_ word: Word) -> String {
        word.text.lowercased().trimmingCharacters(in: .punctuationCharacters)
    }
    // Sorted once and searched by time, so that hours of words stay quick.
    let heard = others.sorted { $0.start < $1.start }
    let isEcho = mine.map { word in
        var low = 0
        var high = heard.count
        while low < high {
            let middle = (low + high) / 2
            if heard[middle].start <= word.start - 1 { low = middle + 1 } else { high = middle }
        }
        let text = key(word)
        return !text.isEmpty
            && heard[low...].prefix { $0.start < word.start + 1 }.contains { key($0) == text }
    }
    var kept: [Word] = []
    var index = 0
    while index < mine.count {
        var end = index
        while end < mine.count, isEcho[end] == isEcho[index] { end += 1 }
        if !isEcho[index] || end - index < run {
            kept += mine[index..<end]
        }
        index = end
    }
    return kept
}
