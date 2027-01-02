import SwiftUI

struct LivePartialLines: View {
    let transcript: LiveTranscript

    var body: some View {
        ForEach([Segment.Speaker.others, .me], id: \.self) { speaker in
            if let text = transcript.partial[speaker], !text.isEmpty {
                LiveLine(speaker: speaker, text: text, time: nil)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
