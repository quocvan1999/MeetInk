import SwiftUI

struct PlayerBar: View {
    @Bindable var player: Player

    var body: some View {
        HStack(spacing: 12) {
            Button(player.isPlaying ? "Tạm dừng" : "Phát", systemImage: player.isPlaying ? "pause.fill" : "play.fill") {
                player.toggle()
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .font(.title2)
            .frame(width: 24)
            .keyboardShortcut(.space, modifiers: .option)
            .help("Phát hoặc tạm dừng (⌥Space)")
            Text(formatTime(player.position))
                .foregroundStyle(.secondary)
            Slider(value: $player.position, in: 0...player.duration) { editing in
                if !editing { player.seek() }
            }
            Text(formatTime(player.duration))
                .foregroundStyle(.secondary)
        }
        .monospacedDigit()
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .glassEffect()
        .padding()
    }
}
