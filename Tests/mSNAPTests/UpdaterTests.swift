import XCTest
@testable import mSNAP

final class UpdaterTests: XCTestCase {
    func testVersionComparison() {
        XCTAssertTrue(VersionCompare.isNewer("v1.0.1", than: "1.0.0"))
        XCTAssertTrue(VersionCompare.isNewer("1.10", than: "1.9.9"))
        XCTAssertFalse(VersionCompare.isNewer("v1.0.0", than: "1.0.0"))
        XCTAssertFalse(VersionCompare.isNewer("0.9", than: "1.0.0"))
    }

    func testInstallScriptQuotesPaths() {
        let script = Updater.installScript(pid: 42, newApp: "/tmp/a b/mSNAP.app",
                                           destination: "/Applis d'essai/mSNAP.app", work: "/tmp/w")
        XCTAssertTrue(script.contains("kill -0 42"))
        XCTAssertTrue(script.contains("'/Applis d'\\''essai/mSNAP.app'"))
    }

    func testBrandLettersOnlyInStandaloneName() {
        XCTAssertEqual(Brand.lowercaseRanges(in: "mSNAP 1.0 — fr.stephan.mSNAP").count, 1)
    }
}
