import SwiftUI

struct LiveSegmentList: View {
    let transcript: LiveTranscript

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 16) {
            ForEach(transcript.segments) { segment in
                LiveLine(speaker: segment.speaker ?? .me, text: segment.text, time: segment.start)
            }
        }
    }
}
