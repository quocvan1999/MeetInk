/// Groups words into sentences: a new segment after end punctuation, a pause of a second, or 40 words.
func makeSegments(_ words: [Word], recordingID: Int64, speaker: Segment.Speaker?) -> [Segment] {
    var segments: [Segment] = []
    var current: Segment?
    var count = 0

    for word in words {
        if var segment = current, word.start - segment.end < 1, count < 40 {
            segment.text += (word.join == true ? "" : " ") + word.text
            segment.end = word.end
            current = segment
            count += 1
        } else {
            if let current { segments.append(current) }
            current = Segment(
                recordingId: recordingID, speaker: speaker, start: word.start, end: word.end, text: word.text)
            count = 1
        }
        if let last = word.text.last, ".?!…".contains(last), let finished = current {
            segments.append(finished)
            current = nil
        }
    }
    if let current { segments.append(current) }
    return segments
}
