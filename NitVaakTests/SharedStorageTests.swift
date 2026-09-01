import XCTest
@testable import NitVaak

final class SharedStorageTests: XCTestCase {
    func testDisplayLanguageDefaultsToGurmukhiAndPunjabi() {
        let suiteName = "SharedStorageTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)
        defaults?.removePersistentDomain(forName: suiteName)
        addTeardownBlock { defaults?.removePersistentDomain(forName: suiteName) }

        XCTAssertEqual(SharedStorage(suiteName: suiteName).displayLanguage, .gurmukhiPunjabi)
    }
}
