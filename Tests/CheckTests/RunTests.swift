import AppKit
import CoreText
import XCTest
@testable import LoomUI
final class RunTests: XCTestCase {
    func testGlyphRunsFollowCoreTextOrderWithoutRenderer() {
        let text = NSMutableAttributedString(string: "abcאב", attributes: [.font: NSFont.systemFont(ofSize: 14)])
        text.addAttribute(.font, value: NSFont.boldSystemFont(ofSize: 18), range: NSRange(location: 0, length: 3))
        for sample: NSAttributedString in [NSAttributedString(string: ""), text] {
            let line = CTLineCreateWithAttributedString(sample)
            let native = CTLineGetGlyphRuns(line) as? [CTRun] ?? []
            let expected = native.map { CTRunGetGlyphCount($0) }.filter { $0 > 0 }
            if sample.length > 0 { XCTAssertGreaterThan(expected.count, 1) }
            let runs = GPUIGlyphRun.runs(in: line)
            XCTAssertEqual(runs.map(\.count), expected)
            XCTAssertEqual(runs.map(\.count), expected)
        }
    }

}
