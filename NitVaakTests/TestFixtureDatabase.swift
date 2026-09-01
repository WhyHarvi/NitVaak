import Foundation
import SQLite3
import XCTest

enum TestFixtureDatabase {
    static func make(testCase: XCTestCase) throws -> URL {
        let bundle = Bundle(for: BundleToken.self)
        let sqlURL = try XCTUnwrap(bundle.url(forResource: "gurbani-test", withExtension: "sql"))
        let sql = try String(contentsOf: sqlURL, encoding: .utf8)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("sqlite")

        var handle: OpaquePointer?
        guard sqlite3_open(url.path, &handle) == SQLITE_OK, let handle else {
            throw NSError(domain: "NitVaakTests", code: 1)
        }
        defer { sqlite3_close(handle) }
        var message: UnsafeMutablePointer<CChar>?
        guard sqlite3_exec(handle, sql, nil, nil, &message) == SQLITE_OK else {
            let description = message.map { String(cString: $0) } ?? "Unknown fixture error"
            sqlite3_free(message)
            throw NSError(domain: "NitVaakTests", code: 2, userInfo: [NSLocalizedDescriptionKey: description])
        }
        testCase.addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return url
    }
}

private final class BundleToken {}

