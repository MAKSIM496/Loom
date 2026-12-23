import Foundation

protocol ModalStackMember: AnyObject {
    associatedtype Window: AnyObject
    var window: Window? { get }
    var isClosing: Bool { get }
    var blocksInput: Bool { get }
    var dimAlpha: CGFloat? { get }
}

struct ModalStack<Modal: AnyObject> {
    private struct Entry {
        weak var modal: Modal?
    }

    private var entries: [Entry] = []

    var presented: [Modal] { entries.compactMap(\.modal) }

    mutating func push(_ modal: Modal) {
        entries.removeAll { $0.modal == nil }
        entries.append(Entry(modal: modal))
    }

    mutating func remove(_ modal: Modal) {
        entries.removeAll { $0.modal == nil || $0.modal === modal }
    }

    func contains(where matches: (Modal) -> Bool) -> Bool {
        entries.contains { $0.modal.map(matches) == true }
    }

    func last(where matches: (Modal) -> Bool) -> Modal? {
        entries.last { $0.modal.map(matches) == true }?.modal
    }
}

extension ModalStack where Modal: ModalStackMember {
    func receivesInput(_ modal: Modal) -> Bool {
        last(where: { $0.window === modal.window && $0.blocksInput }) === modal
    }

    func dimOwner(in window: Modal.Window?, except excluded: Modal? = nil) -> Modal? {
        last(where: { $0 !== excluded && $0.window === window && !$0.isClosing && $0.dimAlpha != nil })
    }
}

import Foundation

protocol ModalDismissing: ModalStackMember {
    associatedtype Overlay: AnyObject
    var key: String? { get }
    var isClosable: Bool { get }
    var overlayPresentation: Overlay? { get }
    func isPresented(in window: Window) -> Bool
}

extension ModalStack where Modal: ModalDismissing {
    func replaced(by key: String?, in window: Modal.Window?, overlay: Modal.Overlay?) -> LazyFilterSequence<[Modal]> {
        let candidates = overlay == nil && key != nil ? presented : []
        return candidates.lazy.filter { $0.key == key && $0.window === window && $0.overlayPresentation == nil }
    }

    func closable(in window: Modal.Window?) -> LazyFilterSequence<[Modal]> {
        presented.lazy.filter { modal in modal.isClosable && (window.map(modal.isPresented) ?? true) }
    }

    func presented(over overlay: Modal.Overlay) -> LazyFilterSequence<[Modal]> {
        presented.lazy.filter { $0.overlayPresentation === overlay }
    }

    func blocksInput(in window: Modal.Window) -> Bool {
        contains { $0.blocksInput && $0.isPresented(in: window) }
    }
}


