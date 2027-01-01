import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationSplitView {
            List {}
        } detail: {
            ContentUnavailableView(
                "Chưa có bản ghi",
                systemImage: "waveform",
                description: Text("Thu âm và import file sẽ có ở bản sau.")
            )
        }
    }
}
