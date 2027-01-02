import SwiftUI

struct LiveLine: View {
    let speaker: Segment.Speaker
    let text: String
    /// Nil while the words may still change.
    let time: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                SpeakerLabel(speaker: speaker)
                if let time {
                    Text(formatTime(time))
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
            Text(text)
                .font(.title3)
                .lineSpacing(4)
                .textSelection(.enabled)
        }
    }
}
