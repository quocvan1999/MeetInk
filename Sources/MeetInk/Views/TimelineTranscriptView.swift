import SwiftUI

struct TimelineTranscriptView: View {
    @Environment(AppModel.self) private var model
    let segments: [Segment]

    var body: some View {
        List(segments) { segment in
            HStack(alignment: .firstTextBaseline, spacing: 16) {
                Button(formatTime(segment.start)) { model.player.play(from: segment.start) }
                    .buttonStyle(.link)
                    .font(.body.monospacedDigit())
                    .frame(width: 64, alignment: .trailing)
                    .help("Phát từ đoạn này")
                VStack(alignment: .leading, spacing: 4) {
                    if let speaker = segment.speaker {
                        SpeakerLabel(speaker: speaker)
                    }
                    Text(segment.text)
                        .font(.title3)
                        .lineSpacing(4)
                        .textSelection(.enabled)
                }
            }
            .padding(.vertical, 8)
            .padding(.horizontal)
            .listRowSeparator(.hidden)
        }
    }
}
