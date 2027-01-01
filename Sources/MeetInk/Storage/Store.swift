import Foundation
import GRDB

/// The SQLite database and the audio files next to it.
struct Store: Sendable {
    private let database: DatabaseQueue
    private let recordingsDirectory: URL

    init(directory: URL) throws {
        recordingsDirectory = directory.appending(path: "Recordings")
        try FileManager.default.createDirectory(at: recordingsDirectory, withIntermediateDirectories: true)
        database = try DatabaseQueue(path: directory.appending(path: "meetink.sqlite").path)
        try Self.migrator.migrate(database)
    }

    private static var migrator: DatabaseMigrator {
        var migrator = DatabaseMigrator()
        migrator.registerMigration("v1") { db in
            try db.create(table: "recording") { t in
                t.autoIncrementedPrimaryKey("id")
                t.column("title", .text).notNull()
                t.column("createdAt", .datetime).notNull()
                t.column("duration", .double).notNull()
                t.column("source", .text).notNull()
                t.column("status", .text).notNull()
                t.column("errorMessage", .text)
                t.column("folder", .text).notNull()
            }
            try db.create(table: "segment") { t in
                t.autoIncrementedPrimaryKey("id")
                t.belongsTo("recording", onDelete: .cascade).notNull()
                t.column("speaker", .text)
                t.column("start", .double).notNull()
                t.column("end", .double).notNull()
                t.column("text", .text).notNull()
            }
            try db.create(virtualTable: "segment_ft", using: FTS5()) { t in
                t.synchronize(withTable: "segment")
                t.tokenizer = .unicode61(diacritics: .remove)
                t.column("text")
            }
        }
        return migrator
    }

    // MARK: Files

    func directory(of recording: Recording) -> URL {
        recordingsDirectory.appending(path: recording.folder)
    }

    /// The audio tracks that exist for a recording, with the speaker each one stands for.
    func tracks(of recording: Recording) -> [(url: URL, speaker: Segment.Speaker?)] {
        let folder = directory(of: recording)
        let candidates: [(String, Segment.Speaker?)] = switch recording.source {
        case .recorded: [(AudioFiles.microphone, .me), (AudioFiles.system, .others)]
        case .imported: [(AudioFiles.imported, nil)]
        }
        return candidates
            .map { (url: folder.appending(path: $0.0), speaker: $0.1) }
            .filter { FileManager.default.fileExists(atPath: $0.url.path) }
    }

    // MARK: Recordings

    /// Inserts a recording and creates its folder.
    func create(title: String, source: Recording.Source, status: Recording.Status) throws -> Recording {
        var recording = Recording(
            title: title, createdAt: .now, duration: 0, source: source, status: status,
            folder: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory(of: recording), withIntermediateDirectories: true)
        try database.write { try recording.insert($0) }
        return recording
    }

    func recording(_ id: Int64) throws -> Recording? {
        try database.read { try Recording.fetchOne($0, key: id) }
    }

    func update(_ recording: Recording) throws {
        try database.write { try recording.update($0) }
    }

    func delete(_ recording: Recording) throws {
        _ = try database.write { try recording.delete($0) }
        try? FileManager.default.removeItem(at: directory(of: recording))
    }

    /// All recordings, newest first, optionally limited to those whose title or transcript matches.
    func recordings(matching search: String) throws -> [Recording] {
        try database.read { db in
            let all = try Recording.order(Column("createdAt").desc).fetchAll(db)
            let query = search.trimmingCharacters(in: .whitespaces)
            guard !query.isEmpty else { return all }
            var ids: Set<Int64> = []
            if let pattern = FTS5Pattern(matchingAllPrefixesIn: query) {
                ids = try Int64.fetchSet(db, sql: """
                    SELECT segment.recordingId FROM segment
                    JOIN segment_ft ON segment_ft.rowid = segment.id
                    WHERE segment_ft MATCH ?
                    """, arguments: [pattern])
            }
            return all.filter { ids.contains($0.id ?? 0) || $0.title.localizedStandardContains(query) }
        }
    }

    /// After a quit or a crash: captured audio goes back to the queue, half-converted imports are removed.
    func recoverInterrupted() throws {
        let interrupted = try database.read { db in
            try Recording
                .filter([Recording.Status.recording.rawValue, Recording.Status.transcribing.rawValue]
                    .contains(Column("status")))
                .fetchAll(db)
        }
        for var recording in interrupted {
            if recording.source == .imported, recording.status == .recording {
                try delete(recording)
            } else {
                recording.status = .queued
                try update(recording)
            }
        }
    }

    func nextQueued() throws -> Recording? {
        try database.read { db in
            try Recording
                .filter(Column("status") == Recording.Status.queued.rawValue)
                .order(Column("createdAt"))
                .fetchOne(db)
        }
    }

    // MARK: Segments

    func segments(of recordingID: Int64) throws -> [Segment] {
        try database.read { db in
            try Segment.filter(Column("recordingId") == recordingID).order(Column("start")).fetchAll(db)
        }
    }

    func replaceSegments(of recordingID: Int64, with segments: [Segment]) throws {
        try database.write { db in
            try Segment.filter(Column("recordingId") == recordingID).deleteAll(db)
            for var segment in segments {
                try segment.insert(db)
            }
        }
    }
}
