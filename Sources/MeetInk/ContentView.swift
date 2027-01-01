import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @Environment(AppModel.self) private var model
    @State private var isInspectorShown = false

    var body: some View {
        @Bindable var model = model

        NavigationSplitView {
            SidebarView()
        } detail: {
            detail
                .onChange(of: model.selected == nil) { _, isEmpty in
                    if isEmpty { isInspectorShown = false }
                }
                .toolbar {
                    ToolbarItemGroup(placement: .primaryAction) {
                        Button(
                            model.active == nil ? "Thu âm" : "Dừng",
                            systemImage: model.active == nil ? "record.circle" : "stop.circle.fill",
                            action: model.toggleRecording
                        )
                        .help(model.active == nil ? "Thu âm" : "Dừng thu")
                        .disabled(model.isStarting)
                        Button("Import", systemImage: "square.and.arrow.down") { model.isImporterShown = true }
                            .help("Import file âm thanh hoặc video")
                    }
                    ToolbarSpacer(.fixed)
                    ToolbarItem(placement: .primaryAction) {
                        Button("Thông tin", systemImage: "info.circle") { isInspectorShown.toggle() }
                            .help("Thông tin bản ghi")
                            .disabled(model.selected == nil)
                    }
                }
                .inspector(isPresented: Binding(
                    get: { isInspectorShown && model.selected != nil },
                    set: { isInspectorShown = $0 }
                )) {
                    if let recording = model.selected {
                        RecordingInspector(recording: recording)
                    }
                }
        }
        .searchable(text: $model.searchText, placement: .sidebar, prompt: "Tìm bản ghi")
        .fileImporter(
            isPresented: $model.isImporterShown,
            allowedContentTypes: [.audio, .movie],
            allowsMultipleSelection: true
        ) { result in
            if case .success(let urls) = result { model.importFiles(urls) }
        }
        .dropDestination(for: URL.self) { urls, _ in
            model.importFiles(urls.filter(\.isFileURL))
            return true
        }
        .alert("MeetInk", isPresented: Binding(
            get: { model.errorMessage != nil },
            set: { if !$0 { model.errorMessage = nil } }
        )) {
        } message: {
            Text(model.errorMessage ?? "")
        }
    }

    @ViewBuilder private var detail: some View {
        if let recording = model.selected {
            TranscriptView(recording: recording)
        } else {
            ContentUnavailableView {
                Label(model.recordings.isEmpty ? "Chưa có bản ghi" : "Chọn một bản ghi", systemImage: "waveform")
            } description: {
                Text("Thu âm cuộc họp, hoặc kéo file âm thanh, video vào đây.")
            } actions: {
                Button("Thu âm", systemImage: "record.circle", action: model.toggleRecording)
                    .buttonStyle(.borderedProminent)
                    .disabled(model.active != nil || model.isStarting)
                Button("Import file…") { model.isImporterShown = true }
            }
        }
    }
}
