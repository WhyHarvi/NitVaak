import Foundation
import SQLite3

enum GurbaniDatabaseError: LocalizedError, Equatable {
    case databaseNotFound
    case openFailed(String)
    case prepareFailed(String)
    case bindFailed(String)
    case queryFailed(String)
    case invalidSchema(String)
    case invalidData(String)

    var errorDescription: String? {
        switch self {
        case .databaseNotFound: "The verified Gurbani database is not installed."
        case .openFailed(let reason): "Could not open the Gurbani database: \(reason)"
        case .prepareFailed(let reason): "Could not prepare a Gurbani query: \(reason)"
        case .bindFailed(let reason): "Could not bind a Gurbani query: \(reason)"
        case .queryFailed(let reason): "A Gurbani query failed: \(reason)"
        case .invalidSchema(let reason): "The Gurbani database schema is unsupported: \(reason)"
        case .invalidData(let reason): "The Gurbani database returned invalid data: \(reason)"
        }
    }
}

enum GurbaniDatabaseBinding {
    case integer(Int)
    case text(String)
}

struct GurbaniDatabaseRow {
    private let statement: OpaquePointer

    init(statement: OpaquePointer) {
        self.statement = statement
    }

    func string(at index: Int32) -> String? {
        guard sqlite3_column_type(statement, index) != SQLITE_NULL,
              let bytes = sqlite3_column_text(statement, index) else { return nil }
        return String(cString: bytes)
    }

    func integer(at index: Int32) -> Int? {
        guard sqlite3_column_type(statement, index) != SQLITE_NULL else { return nil }
        return Int(sqlite3_column_int64(statement, index))
    }
}

final class GurbaniDatabase: @unchecked Sendable {
    private var handle: OpaquePointer?
    private let lock = NSLock()

    init(url: URL) throws {
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw GurbaniDatabaseError.databaseNotFound
        }
        let flags = SQLITE_OPEN_READONLY | SQLITE_OPEN_FULLMUTEX
        guard sqlite3_open_v2(url.path, &handle, flags, nil) == SQLITE_OK, handle != nil else {
            let message = handle.map { String(cString: sqlite3_errmsg($0)) } ?? "Unknown SQLite error"
            if let handle { sqlite3_close(handle) }
            handle = nil
            throw GurbaniDatabaseError.openFailed(message)
        }
        try validateRequiredSchema()
    }

    deinit {
        if let handle { sqlite3_close(handle) }
    }

    func query<T>(
        _ sql: String,
        bindings: [GurbaniDatabaseBinding] = [],
        transform: (GurbaniDatabaseRow) throws -> T
    ) throws -> [T] {
        lock.lock()
        defer { lock.unlock() }
        guard let handle else { throw GurbaniDatabaseError.openFailed("Database is closed") }

        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(handle, sql, -1, &statement, nil) == SQLITE_OK, let statement else {
            throw GurbaniDatabaseError.prepareFailed(String(cString: sqlite3_errmsg(handle)))
        }
        defer { sqlite3_finalize(statement) }

        for (offset, binding) in bindings.enumerated() {
            let index = Int32(offset + 1)
            let status: Int32
            switch binding {
            case .integer(let value):
                status = sqlite3_bind_int64(statement, index, sqlite3_int64(value))
            case .text(let value):
                status = sqlite3_bind_text(statement, index, value, -1, Self.sqliteTransient)
            }
            guard status == SQLITE_OK else {
                throw GurbaniDatabaseError.bindFailed(String(cString: sqlite3_errmsg(handle)))
            }
        }

        var results: [T] = []
        while true {
            switch sqlite3_step(statement) {
            case SQLITE_ROW:
                results.append(try transform(GurbaniDatabaseRow(statement: statement)))
            case SQLITE_DONE:
                return results
            default:
                throw GurbaniDatabaseError.queryFailed(String(cString: sqlite3_errmsg(handle)))
            }
        }
    }

    private func validateRequiredSchema() throws {
        let expected = Set(["lines", "shabads", "sources", "sections", "writers"])
        let tables: [String] = try query(
            "SELECT name FROM sqlite_master WHERE type = 'table' AND name IN ('lines','shabads','sources','sections','writers')"
        ) { row in
            guard let name = row.string(at: 0) else { throw GurbaniDatabaseError.invalidData("Missing table name") }
            return name
        }
        let missing = expected.subtracting(tables)
        guard missing.isEmpty else {
            throw GurbaniDatabaseError.invalidSchema("Missing tables: \(missing.sorted().joined(separator: ", "))")
        }
    }

    private static let sqliteTransient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
}

