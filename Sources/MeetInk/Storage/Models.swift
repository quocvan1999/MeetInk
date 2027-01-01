import Foundation
import GRDB

struct Recording: Codable, Identifiable, Hashable, FetchableRecord, MutablePersistableRecord {
    enum Source: String, Codable {
        case recorded, imported
    }

    enum Status: String, Codable {
        case recording, queued, transcribing, done, failed
    }

    var id: Int64?
    var title: String
    var createdAt: Date
    var duration: Double
    var source: Source
    var status: Status
    var errorMessage: String?
    /// Folder name under the recordings directory.
    var folder: String

    mutating func didInsert(_ inserted: InsertionSuccess) {
        id = inserted.rowID
    }
}

struct Segment: Codable, Identifiable, Hashable, FetchableRecord, MutablePersistableRecord {
    enum Speaker: String, Codable {
        case me, others
    }

    var id: Int64?
    var recordingId: Int64
    /// Nil for imported files, which have a single mixed track.
    var speaker: Speaker?
    var start: Double
    var end: Double
    var text: String

    mutating func didInsert(_ inserted: InsertionSuccess) {
        id = inserted.rowID
    }
}
