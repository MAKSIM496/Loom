import XCTest
@testable import LoomUI

final class ModalClosingTests: XCTestCase {
    private final class Window {}
    private final class Overlay {}

    private final class Sheet: ModalDismissing {
        weak var window: Window?
        var isClosing = false
        var blocksInput: Bool { !isClosing && !passive }
        var dimAlpha: CGFloat? { nil }
        let key: String?
        let isClosable: Bool
        let overlayPresentation: Overlay?
        let passive: Bool
        var onClose: () -> Void = {}

        init(_ window: Window?, key: String? = nil, closable: Bool = true, overlay: Overlay? = nil, passive: Bool = false) {
            self.window = window
            self.key = key
            isClosable = closable
            overlayPresentation = overlay
            self.passive = passive
        }

        func isPresented(in window: Window) -> Bool { self.window === window }

        func close() {
            isClosing = true
            window = nil
            onClose()
        }
    }

    private let window = Window()
    private let other = Window()

    private func stack(_ sheets: [Sheet]) -> ModalStack<Sheet> {
        var stack = ModalStack<Sheet>()
        sheets.forEach { stack.push($0) }
        return stack
    }

    private func same(_ found: some Sequence<Sheet>, _ expected: [Sheet], line: UInt = #line) {
        XCTAssertEqual(found.map(ObjectIdentifier.init), expected.map(ObjectIdentifier.init), line: line)
    }

    func testAKeyReplacesOnlyItsOwnModalsOfTheSameWindow() {
        let overlay = Overlay()
        let sheets = [Sheet(window, key: "a"), Sheet(window, key: "b"), Sheet(other, key: "a"), Sheet(window, key: "a", overlay: overlay), Sheet(window), Sheet(window, key: "a")]
        let stack = stack(sheets)
        same(stack.replaced(by: "a", in: window, overlay: nil), [sheets[0], sheets[5]])
        same(stack.replaced(by: "a", in: window, overlay: overlay), [])
        same(stack.replaced(by: nil, in: window, overlay: nil), [])
        same(stack.replaced(by: "c", in: window, overlay: nil), [])
    }

    func testClosingAllSkipsLockedModalsAndOtherWindows() {
        let sheets = [Sheet(window), Sheet(window, closable: false), Sheet(other)]
        let stack = stack(sheets)
        same(stack.closable(in: window), [sheets[0]])
        same(stack.closable(in: nil), [sheets[0], sheets[2]])
    }

    func testAModalThatLeavesWhileOthersCloseIsNotClosedAgain() {
        let first = Sheet(window), second = Sheet(window)
        let stack = stack([first, second])
        first.onClose = { second.window = nil }
        var closed: [ObjectIdentifier] = []
        for sheet in stack.closable(in: window) {
            closed.append(ObjectIdentifier(sheet))
            sheet.close()
        }
        XCTAssertEqual(closed, [ObjectIdentifier(first)])
    }

    func testAnOverlayFindsItsModalsAndOnlyActiveOnesBlockInput() {
        let overlay = Overlay()
        let sheets = [Sheet(window, overlay: overlay), Sheet(window), Sheet(other, overlay: Overlay()), Sheet(other, passive: true)]
        let stack = stack(sheets)
        same(stack.presented(over: overlay), [sheets[0]])
        XCTAssertTrue(stack.blocksInput(in: window))
        XCTAssertTrue(stack.blocksInput(in: other))
        sheets[2].isClosing = true
        XCTAssertFalse(stack.blocksInput(in: other))
    }

}
