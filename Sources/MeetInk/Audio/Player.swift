import AVFoundation
import Observation

/// Plays the tracks of one recording together.
@MainActor
@Observable
final class Player {
    private(set) var isPlaying = false
    private(set) var duration = 0.0
    var position = 0.0

    @ObservationIgnored private var players: [AVAudioPlayer] = []
    @ObservationIgnored private var timer: Timer?

    func load(_ urls: [URL]) {
        pause()
        players = urls.compactMap { try? AVAudioPlayer(contentsOf: $0) }
        duration = players.map(\.duration).max() ?? 0
        position = 0
    }

    func toggle() {
        isPlaying ? pause() : play()
    }

    func play(from time: Double? = nil) {
        guard let first = players.first else { return }
        players.forEach { $0.pause() }
        if let time { position = time }
        if position >= duration { position = 0 }
        let start = first.deviceCurrentTime + 0.05
        for player in players where position < player.duration {
            player.currentTime = position
            player.play(atTime: start)
        }
        isPlaying = true
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    func pause() {
        players.forEach { $0.pause() }
        timer?.invalidate()
        timer = nil
        isPlaying = false
    }

    /// Moves to `position` after the slider was dragged.
    func seek() {
        if isPlaying { play() }
    }

    private func tick() {
        guard let playing = players.filter(\.isPlaying).max(by: { $0.duration < $1.duration }) else {
            pause()
            position = duration
            return
        }
        position = playing.currentTime
    }
}
