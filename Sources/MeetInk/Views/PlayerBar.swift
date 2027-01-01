import SwiftUI

struct PlayerBar: View {
    @Bindable var player: Player

    var body: some View {
        HStack {
            Button(player.isPlaying ? "Tạm dừng" : "Phát", systemImage: player.isPlaying ? "pause.fill" : "play.fill") {
                player.toggle()
            }
            .labelStyle(.iconOnly)
            .keyboardShortcut(.space, modifiers: .option)
            Slider(value: $player.position, in: 0...player.duration) { editing in
                if !editing { player.seek() }
            }
            Text("\(formatTime(player.position)) / \(formatTime(player.duration))")
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(.bar)
    }
}
