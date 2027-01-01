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
        }
        .searchable(text: $model.searchText, placement: .sidebar, prompt: "Tìm bản ghi")
        .inspector(isPresented: $isInspectorShown) {
            if let recording = model.selected {
                RecordingInspector(recording: recording)
            }
        }
        .toolbar {
            ToolbarItem {
                Button(
                    model.active == nil ? "Thu âm" : "Dừng",
                    systemImage: model.active == nil ? "record.circle" : "stop.circle",
                    action: model.toggleRecording
                )
                .disabled(model.isStarting)
            }
            ToolbarItem {
                Button("Import", systemImage: "square.and.arrow.down") { model.isImporterShown = true }
            }
            ToolbarSpacer(.fixed)
            ToolbarItem {
                Button("Thông tin", systemImage: "info.circle") { isInspectorShown.toggle() }
            }
        }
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
            ContentUnavailableView(
                model.recordings.isEmpty ? "Chưa có bản ghi" : "Chọn một bản ghi",
                systemImage: "waveform",
                description: Text("Bấm Thu âm, Import, hoặc kéo file âm thanh vào đây.")
            )
        }
    }
}
