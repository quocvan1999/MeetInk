import SwiftUI

struct TranscriptView: View {
    @Environment(AppModel.self) private var model
    let recording: Recording

    var body: some View {
        content
            .navigationTitle(recording.title)
            .navigationSubtitle(recording.createdAt.formatted(date: .long, time: .shortened))
            .safeAreaBar(edge: .bottom) {
                if model.player.duration > 0 {
                    PlayerBar(player: model.player)
                }
            }
    }

    @ViewBuilder private var content: some View {
        if !model.segments.isEmpty {
            List(model.segments) { segment in
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline) {
                        if let speaker = segment.speaker {
                            Text(speaker == .me ? "Tôi" : "Người khác")
                                .font(.headline)
                                .foregroundStyle(speaker == .me ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                        }
                        Button(formatTime(segment.start)) { model.player.play(from: segment.start) }
                            .buttonStyle(.link)
                            .font(.subheadline.monospacedDigit())
                            .help("Phát từ đoạn này")
                    }
                    Text(segment.text)
                        .font(.title3)
                        .lineSpacing(4)
                        .textSelection(.enabled)
                }
                .padding(.vertical, 8)
                .padding(.horizontal)
                .listRowSeparator(.hidden)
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
