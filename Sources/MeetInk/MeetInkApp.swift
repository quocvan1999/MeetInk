import Sparkle
import SwiftUI

@main
struct MeetInkApp: App {
    private let updaterController = SPUStandardUpdaterController(
        startingUpdater: true,
        updaterDelegate: nil,
        userDriverDelegate: nil
    )
    @State private var model: AppModel

    init() {
        // Without its database the app cannot do anything, so a failure here is fatal.
        let support = URL.applicationSupportDirectory.appending(path: "MeetInk")
        let store = try! Store(directory: support)
        let engine = TinyASREngine(modelDirectory: Bundle.main.resourceURL!.appending(path: "Models"))
        _model = State(initialValue: AppModel(store: store, engine: engine))
    }

    var body: some Scene {
        Window("MeetInk", id: "main") {
            ContentView()
                .environment(model)
        }
        .commands {
            CommandGroup(after: .appInfo) {
                CheckForUpdatesView(updater: updaterController.updater)
            }
            CommandGroup(replacing: .newItem) {
                Button(model.active == nil ? "Bắt đầu thu âm" : "Dừng thu âm", action: model.toggleRecording)
                    .keyboardShortcut("r")
                Button("Import file…") { model.isImporterShown = true }
                    .keyboardShortcut("o")
            }
            SidebarCommands()
            InspectorCommands()
        }

        Settings {
            VocabularySettingsView()
        }

        MenuBarExtra("Đang thu", systemImage: "record.circle", isInserted: .constant(model.active != nil)) {
            Button("Dừng thu âm", action: model.toggleRecording)
        }
    }
}
