import SwiftUI

struct RecordingInspector: View {
    let recording: Recording

    var body: some View {
        Form {
            LabeledContent("Ngày", value: recording.createdAt.formatted(date: .abbreviated, time: .shortened))
            LabeledContent("Thời lượng", value: formatTime(recording.duration))
            LabeledContent("Nguồn", value: recording.source == .recorded ? "Thu trong app" : "Import")
        }
        .formStyle(.grouped)
    }
}
