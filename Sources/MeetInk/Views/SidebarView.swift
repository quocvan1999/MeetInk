import SwiftUI

struct SidebarView: View {
    @Environment(AppModel.self) private var model
    @State private var renaming: Recording?
    @State private var deleting: Recording?
    @State private var title = ""

    var body: some View {
        @Bindable var model = model

        List(selection: $model.selectedID) {
            ForEach(groupByDay(model.recordings), id: \.title) { group in
                Section(group.title) {
                    ForEach(group.recordings) { recording in
                        // The tag must have the non-optional selection type, or rows cannot be clicked.
                        row(recording).tag(recording.id!)
                    }
                }
            }
        }
        .contextMenu(forSelectionType: Int64.self) { ids in
            if let recording = model.recordings.first(where: { ids.contains($0.id!) }) {
                let isBusy = [Recording.Status.recording, .transcribing].contains(recording.status)
                Button("Đổi tên…") {
                    title = recording.title
                    renaming = recording
                }
                Button("Chép lại") { model.transcribeAgain(recording) }
                    .disabled(isBusy)
                Divider()
                Button("Xoá…", role: .destructive) { deleting = recording }
                    .disabled(recording.status == .recording)
            }
        }
        .navigationSplitViewColumnWidth(min: 200, ideal: 260)
        .alert("Đổi tên bản ghi", isPresented: Binding(
            get: { renaming != nil }, set: { if !$0 { renaming = nil } }
        ), presenting: renaming) { recording in
            TextField("Tên", text: $title)
            Button("Lưu") { model.rename(recording, to: title) }
            Button("Huỷ", role: .cancel) {}
        }
        .confirmationDialog("Xoá bản ghi này?", isPresented: Binding(
            get: { deleting != nil }, set: { if !$0 { deleting = nil } }
        ), presenting: deleting) { recording in
            Button("Xoá", role: .destructive) { model.delete(recording) }
        } message: { recording in
            Text("“\(recording.title)” cùng file âm thanh và bản chép lời sẽ bị xoá vĩnh viễn.")
        }
    }

    private func row(_ recording: Recording) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(recording.title)
                    .lineLimit(1)
                status(of: recording)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: recording.source == .recorded ? "mic" : "waveform")
        }
        .padding(.vertical, 2)
    }

    @ViewBuilder private func status(of recording: Recording) -> some View {
        switch recording.status {
        case .recording:
            Text(model.active?.id == recording.id ? "Đang thu" : "Đang import")
        case .queued:
            Text("Chờ chép lời · \(formatTime(recording.duration))")
        case .transcribing:
            ProgressView(value: model.progress)
        case .done:
            Text(recordingSubtitle(recording))
        case .failed:
            Label("Chép lời lỗi · \(formatTime(recording.duration))", systemImage: "exclamationmark.triangle")
        }
    }
}
