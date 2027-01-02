import SwiftUI

struct PlainTranscriptView: View {
    let segments: [Segment]

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                ForEach(makeParagraphs(segments)) { paragraph in
                    VStack(alignment: .leading, spacing: 4) {
                        if let speaker = paragraph.speaker {
                            SpeakerLabel(speaker: speaker)
                        }
                        Text(paragraph.text)
                            .font(.title3)
                            .lineSpacing(4)
                            .textSelection(.enabled)
                    }
                }
            }
            .frame(maxWidth: 720, alignment: .leading)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
    }
}
