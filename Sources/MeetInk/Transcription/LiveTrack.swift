import Foundation
import Synchronization

/// Runs one track's live recognition on its own queue, so that it never delays writing the audio to disk.
final class LiveTrack: Sendable {
    private let queue = DispatchQueue(label: "MeetInk.LiveTrack", qos: .userInitiated)
    private let session: any LiveSession
    private let onUpdate: @MainActor @Sendable (LiveUpdate) -> Void
    /// Samples waiting for the recognizer, and whether it fell too far behind to go on.
    private let backlog = Mutex((samples: 0, isStopped: false))

    init(session: any LiveSession, onUpdate: @escaping @MainActor @Sendable (LiveUpdate) -> Void) {
        self.session = session
        self.onUpdate = onUpdate
    }

    func feed(_ samples: [Float]) {
        let (overflowed, isStopped) = backlog.withLock { state in
            let wasStopped = state.isStopped
            state.samples += samples.count
            // Half a minute behind: a slow machine must not pile audio up in memory for the whole meeting.
            state.isStopped = wasStopped || state.samples > Int(AudioFiles.sampleRate * 30)
            return (state.isStopped && !wasStopped, state.isStopped)
        }
        if overflowed {
            queue.async { [self] in
                send(LiveUpdate(partial: [Word(text: "Chữ trực tiếp tạm dừng vì máy đang quá tải.", start: 0, end: 0, join: nil)]))
            }
        }
        guard !isStopped else { return }
        queue.async { [self] in
            backlog.withLock { $0.samples -= samples.count }
            if let update = session.push(samples) { send(update) }
        }
    }

    private func send(_ update: LiveUpdate) {
        // The main queue keeps updates in order, which unstructured tasks do not promise.
        DispatchQueue.main.async { [onUpdate] in
            MainActor.assumeIsolated { onUpdate(update) }
        }
    }
}
