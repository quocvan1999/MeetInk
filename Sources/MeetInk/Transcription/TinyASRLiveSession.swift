import CTinyASR
import Foundation

final class TinyASRLiveSession: LiveSession, @unchecked Sendable {
    private struct Event: Decodable {
        let type: String
        let words: [Word]?
        let open: [Word]?
        let tail: [Word]?
    }

    private let session: OpaquePointer

    init(_ session: OpaquePointer) {
        self.session = session
    }

    deinit {
        tinyasr_session_free(session)
    }

    func push(_ samples: [Float]) -> LiveUpdate? {
        guard let json = samples.withUnsafeBufferPointer({
            tinyasr_session_push(session, $0.baseAddress, $0.count)
        }) else { return nil }
        let data = Data(String(cString: json).utf8)
        guard let events = try? JSONDecoder().decode([Event].self, from: data), !events.isEmpty else { return nil }
        var update = LiveUpdate()
        for event in events {
            if event.type == "commit" {
                update.committed += event.words ?? []
                update.partial = []
            } else if event.type == "partial" {
                update.partial = (event.open ?? []) + (event.tail ?? [])
            }
        }
        return update
    }
}
