import SwiftUI

struct TranscriptView: View {
    @Environment(AppModel.self) private var model
    let recording: Recording

    var body: some View {
        content
            .navigationTitle(recording.title)
            .safeAreaInset(edge: .bottom) {
                if model.player.duration > 0 {
                    PlayerBar(player: model.player)
                }
            }
    }

    @ViewBuilder private var content: some View {
        if !model.segments.isEmpty {
            List(model.segments) { segment in
                HStack(alignment: .firstTextBaseline) {
                    Button(formatTime(segment.start)) { model.player.play(from: segment.start) }
                        .buttonStyle(.link)
                        .monospacedDigit()
                    VStack(alignment: .leading) {
                        if let speaker = segment.speaker {
                            Text(speaker == .me ? "Tôi" : "Người khác")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Text(segment.text)
                            .textSelection(.enabled)
                    }
                }
            }
        } else {
            switch recording.status {
            case .recording:
                ContentUnavailableView(
                    model.active?.id == recording.id ? "Đang thu âm" : "Đang import",
                    systemImage: "waveform",
                    description: Text("Bản chép lời có sau khi xong."))
            case .queued:
                ContentUnavailableView("Chờ chép lời", systemImage: "clock")
            case .transcribing:
                ProgressView("Đang chép lời…", value: model.progress)
                    .padding()
            case .done:
                ContentUnavailableView(
                    "Không nghe thấy lời nói", systemImage: "speaker.slash",
                    description: Text(
                        "Kiểm tra micro và quyền System Audio Recording trong System Settings > Privacy & Security."))
            case .failed:
                ContentUnavailableView {
                    Label("Chép lời lỗi", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(recording.errorMessage ?? "")
                } actions: {
                    Button("Chép lại") { model.transcribeAgain(recording) }
                }
            }
        }
    }
}
