import SwiftUI

struct SpeakerLabel: View {
    let speaker: Segment.Speaker

    var body: some View {
        Text(speakerName(speaker))
            .font(.headline)
            .foregroundStyle(speaker == .me ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
    }
}
