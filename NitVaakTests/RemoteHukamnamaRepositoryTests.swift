import XCTest
@testable import NitVaak

final class RemoteHukamnamaRepositoryTests: XCTestCase {
    override func tearDown() {
        TestURLProtocol.handler = nil
        super.tearDown()
    }

    func testVerifiedResponseMapsToStableReferences() async throws {
        TestURLProtocol.handler = { request in
            XCTAssertEqual(request.url?.path, "/v1/hukamnama/today")
            return (200, Self.payload(datasetVersion: SharedConstants.datasetVersion))
        }
        let record = try await repository().today()
        XCTAssertEqual(record.source, .sgpc)
        XCTAssertEqual(record.shabadID, "7J3")
        XCTAssertEqual(record.startingLineID, "7Q7V")
        XCTAssertEqual(record.endingLineID, "N17H")
        XCTAssertEqual(record.ang, 690)
        XCTAssertEqual(record.punjabiExplanation, "ਇਹ ਪੰਜਾਬੀ ਵਿਆਖਿਆ ਹੈ।")
        XCTAssertEqual(record.englishTranslation, "This is the English translation.")
    }

    func testDatasetMismatchIsRejected() async {
        TestURLProtocol.handler = { _ in (200, Self.payload(datasetVersion: "future")) }
        do {
            _ = try await repository().today()
            XCTFail("Expected the mismatched corpus version to fail")
        } catch {
            XCTAssertEqual(error as? RemoteHukamnamaError, .datasetMismatch("future"))
        }
    }

    func testNotPublishedIsUnavailable() async {
        TestURLProtocol.handler = { _ in (404, Data("{}".utf8)) }
        do {
            _ = try await repository().today()
            XCTFail("Expected a not-published response to fail")
        } catch {
            XCTAssertEqual(error as? RemoteHukamnamaError, .unavailable)
        }
    }

    func testLatestRequestsTheLatestEndpoint() async throws {
        TestURLProtocol.handler = { request in
            XCTAssertEqual(request.url?.path, "/v1/hukamnama/latest")
            return (200, Self.payload(datasetVersion: SharedConstants.datasetVersion))
        }
        let record = try await repository().latest()
        XCTAssertEqual(record.shabadID, "7J3")
    }

    func testHukamnamaForDateRequestsThatSpecificDate() async throws {
        TestURLProtocol.handler = { request in
            XCTAssertEqual(request.url?.path, "/v1/hukamnama/2026-08-31")
            return (200, Self.payload(datasetVersion: SharedConstants.datasetVersion))
        }
        let date = try XCTUnwrap(HukamnamaDay.date(from: "2026-08-31"))
        let record = try await repository().hukamnama(for: date)
        XCTAssertEqual(record.shabadID, "7J3")
    }

    func testAvailableDatesDecodesTheDateList() async throws {
        TestURLProtocol.handler = { request in
            XCTAssertEqual(request.url?.path, "/v1/hukamnama/available")
            XCTAssertTrue(request.url?.query?.contains("month=2026-09") ?? false)
            return (200, Data("""
            { "month": "2026-09", "dates": ["2026-09-01", "2026-09-02"] }
            """.utf8))
        }
        let dates = try await repository().availableDates(inMonth: "2026-09")
        XCTAssertEqual(dates, ["2026-09-01", "2026-09-02"])
    }

    private func repository() -> RemoteHukamnamaRepository {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [TestURLProtocol.self]
        return RemoteHukamnamaRepository(
            baseURL: URL(string: "https://hukamnama.example"),
            session: URLSession(configuration: configuration)
        )
    }

    private static func payload(datasetVersion: String) -> Data {
        Data("""
        {
          "id": "2026-08-31",
          "status": "verified",
          "date": "2026-08-31",
          "ang": 690,
          "shabadId": "7J3",
          "startLineId": "7Q7V",
          "endLineId": "N17H",
          "source": "sgpc",
          "sourceURL": "https://sgpc.net/31-aug-2026/",
          "datasetVersion": "\(datasetVersion)",
          "verifiedAt": "2026-08-31T04:30:00.000Z",
          "punjabiExplanation": "ਇਹ ਪੰਜਾਬੀ ਵਿਆਖਿਆ ਹੈ।",
          "englishTranslation": "This is the English translation."
        }
        """.utf8)
    }
}

private final class TestURLProtocol: URLProtocol {
    static var handler: ((URLRequest) throws -> (Int, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        do {
            let (status, data) = try Self.handler?(request) ?? (500, Data())
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: status,
                httpVersion: nil,
                headerFields: ["Content-Type": "application/json"]
            )!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}
