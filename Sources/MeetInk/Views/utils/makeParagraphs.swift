/// Joins consecutive segments into paragraphs; a new one starts when the speaker changes or after a pause.
func makeParagraphs(_ segments: [Segment], pause: Double = 2) -> [Paragraph] {
    var paragraphs: [Paragraph] = []
    var end = 0.0
    for segment in segments {
        if let last = paragraphs.last, last.speaker == segment.speaker, segment.start - end < pause {
            paragraphs[paragraphs.count - 1].text += " " + segment.text
        } else {
            paragraphs.append(Paragraph(id: paragraphs.count, speaker: segment.speaker, text: segment.text))
        }
        end = segment.end
    }
    return paragraphs
}
