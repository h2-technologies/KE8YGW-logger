import XCTest

@testable import KE8YGWLogger

final class NodeClientTests: XCTestCase {
    func testTheEmbeddedCoreAnswers() throws {
        let core = try NodeClient.version()
        XCTAssertEqual(core.abi, NodeClient.supportedABI)
        XCTAssertFalse(core.version.isEmpty)
    }

    func testTheAppAndCoreVersionsAgree() throws {
        let app = try XCTUnwrap(
            Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        )
        // Apple allows only digits and dots, so the core's "-alpha.0" is dropped.
        let core = try NodeClient.version().version.split(separator: "-").first.map(String.init)
        XCTAssertEqual(core, app)
    }

    func testAnUnknownMethodIsRefused() {
        XCTAssertThrowsError(try NodeClient.call("qso.missing", as: NodeVersion.self)) { error in
            guard case NodeError.refused(code: -32601, _) = error else {
                return XCTFail("unexpected error: \(error)")
            }
        }
    }

    func testBadInputIsAnsweredAndDoesNotCrash() {
        for request in [Data(), Data([0xFF, 0x00]), Data("{".utf8)] {
            let reply = String(decoding: NodeClient.send(request), as: UTF8.self)
            XCTAssertTrue(reply.contains("-32700"), reply)
        }
    }
}
