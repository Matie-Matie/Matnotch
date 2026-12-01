import Foundation
import SQLite3

/// Tiny SQLite wrapper over the system library — same approach as MatieAC:
/// no external dependencies, one file, typed access only.
final class Store {
    private var db: OpaquePointer?

    private let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

    init?() {
        let fm = FileManager.default
        guard let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        let dir = base.appendingPathComponent("Mattch", isDirectory: true)
        do {
            try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        } catch {
            NSLog("[Mattch] could not create app support dir: \(error)")
            return nil
        }

        var handle: OpaquePointer?
        let path = dir.appendingPathComponent("mattch.sqlite").path
        guard sqlite3_open(path, &handle) == SQLITE_OK else {
            NSLog("[Mattch] sqlite open failed at \(path)")
            sqlite3_close(handle)
            return nil
        }
        db = handle

        exec("""
        PRAGMA journal_mode = WAL;
        CREATE TABLE IF NOT EXISTS notes (
            id TEXT PRIMARY KEY,
            body TEXT NOT NULL,
            created_at REAL NOT NULL,
            updated_at REAL NOT NULL
        );
        """)
        NSLog("[Mattch] store ready at \(path)")
    }

    deinit {
        sqlite3_close(db)
    }

    // MARK: - Notes

    func recentNotes(limit: Int = 20) -> [Note] {
        let sql = "SELECT id, body, created_at, updated_at FROM notes ORDER BY updated_at DESC LIMIT ?;"
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return [] }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_int(stmt, 1, Int32(limit))

        var notes: [Note] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            guard let idText = sqlite3_column_text(stmt, 0),
                  let bodyText = sqlite3_column_text(stmt, 1)
            else { continue }
            notes.append(
                Note(
                    id: String(cString: idText),
                    body: String(cString: bodyText),
                    createdAt: Date(timeIntervalSince1970: sqlite3_column_double(stmt, 2)),
                    updatedAt: Date(timeIntervalSince1970: sqlite3_column_double(stmt, 3))
                )
            )
        }
        return notes
    }

    func upsert(_ note: Note) {
        let sql = """
        INSERT INTO notes (id, body, created_at, updated_at)
        VALUES (?, ?, ?, ?)
        ON CONFLICT(id) DO UPDATE SET body = excluded.body, updated_at = excluded.updated_at;
        """
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return }
        defer { sqlite3_finalize(stmt) }

        sqlite3_bind_text(stmt, 1, note.id, -1, transient)
        sqlite3_bind_text(stmt, 2, note.body, -1, transient)
        sqlite3_bind_double(stmt, 3, note.createdAt.timeIntervalSince1970)
        sqlite3_bind_double(stmt, 4, note.updatedAt.timeIntervalSince1970)
        sqlite3_step(stmt)
    }

    func deleteNote(id: String) {
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, "DELETE FROM notes WHERE id = ?;", -1, &stmt, nil) == SQLITE_OK else {
            return
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, id, -1, transient)
        sqlite3_step(stmt)
    }

    // MARK: - Helpers

    private func exec(_ sql: String) {
        var error: UnsafeMutablePointer<CChar>?
        if sqlite3_exec(db, sql, nil, nil, &error) != SQLITE_OK {
            if let error { NSLog("[Mattch] sqlite error: \(String(cString: error))") }
            sqlite3_free(error)
        }
    }
}
