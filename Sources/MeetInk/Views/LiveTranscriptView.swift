import SwiftUI

struct LiveTranscriptView: View {
    let transcript: LiveTranscript

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Separate views, so that a changing partial line does not redraw the whole meeting.
                LiveSegmentList(transcript: transcript)
                LivePartialLines(transcript: transcript)
            }
            .frame(maxWidth: 720, alignment: .leading)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        // Follows new words, unless the reader has scrolled up.
        .defaultScrollAnchor(.bottom)
        // A short transcript still starts at the top.
        .defaultScrollAnchor(.top, for: .alignment)
    }
}
