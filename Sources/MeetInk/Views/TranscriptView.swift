import SwiftUI

struct TranscriptView: View {
    @Environment(AppModel.self) private var model
    let recording: Recording
    @State private var mode = TranscriptMode.text
    @State private var isCopied = false

    var body: some View {
        content
            .navigationTitle(recording.title)
            .navigationSubtitle(recording.createdAt.formatted(date: .long, time: .shortened))
            .safeAreaBar(edge: .bottom) {
                if model.player.duration > 0 {
                    PlayerBar(player: model.player)
                }
            }
            .toolbar {
                if !model.segments.isEmpty {
                    ToolbarItem(placement: .principal) {
                        Picker("Kiểu xem", selection: $mode) {
                            Text("Nội dung").tag(TranscriptMode.text)
                            Text("Mốc thời gian").tag(TranscriptMode.timeline)
                        }
                        .pickerStyle(.segmented)
                    }
                    ToolbarItem(placement: .primaryAction) {
                        Button("Sao chép tất cả", systemImage: isCopied ? "checkmark" : "doc.on.doc", action: copyAll)
                            .help("Sao chép toàn bộ nội dung theo kiểu đang xem")
                    }
                }
            }
    }

    private func copyAll() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(transcriptText(model.segments, mode: mode), forType: .string)
        isCopied = true
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            isCopied = false
        }
    }

    @ViewBuilder private var content: some View {
        if model.active?.id == recording.id {
            LiveTranscriptView(transcript: model.live)
        } else if !model.segments.isEmpty {
            switch mode {
            case .text:
                PlainTranscriptView(segments: model.segments)
            case .timeline:
                TimelineTranscriptView(segments: model.segments)
            }
        } else {
            switch recording.status {
            case .recording:
                ContentUnavailableView(
                    "Đang import",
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
