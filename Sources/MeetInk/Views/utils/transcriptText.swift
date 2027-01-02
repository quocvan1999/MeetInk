/// The whole transcript as it is copied, in the layout of the chosen view.
func transcriptText(_ segments: [Segment], mode: TranscriptMode) -> String {
    switch mode {
    case .text:
        makeParagraphs(segments)
            .map { paragraph in
                paragraph.speaker.map { "\(speakerName($0)): \(paragraph.text)" } ?? paragraph.text
            }
            .joined(separator: "\n\n")
    case .timeline:
        segments
            .map { segment in
                let speaker = segment.speaker.map { "\(speakerName($0)): " } ?? ""
                return "[\(formatTime(segment.start))] \(speaker)\(segment.text)"
            }
            .joined(separator: "\n")
    }
}
