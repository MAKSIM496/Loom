import AppKit
import CoreText
struct GPUIRasterFont {
    struct Identity: Hashable {
        fileprivate let font: NSFont
    }

    fileprivate let native: CTFont

    var identity: Identity { Identity(font: native as NSFont) }
    var size: CGFloat { CTFontGetSize(native) }
    var hasColorGlyphs: Bool { CTFontGetSymbolicTraits(native).contains(.traitColorGlyphs) }

    func bounds(of glyph: CGGlyph) -> CGRect {
        var glyph = glyph
        var box = CGRect.zero
        CTFontGetBoundingRectsForGlyphs(native, .horizontal, &glyph, &box, 1)
        return box
    }

    func draw(_ glyph: CGGlyph, in context: CGContext) {
        var glyph = glyph
        var origin = CGPoint.zero
        CTFontDrawGlyphs(native, &glyph, &origin, 1, context)
    }

    func draw(_ glyphs: [CGGlyph], positions: [CGPoint], in context: CGContext) {
        CTFontDrawGlyphs(native, glyphs, positions, glyphs.count, context)
    }
}

struct GPUIGlyphRun {
    private static let fontKey = kCTFontAttributeName as NSString
    private static let delegateKey = kCTRunDelegateAttributeName as NSString
    private static let contextKey = kCTForegroundColorFromContextAttributeName as NSString
    private static let plainAttributes = [NSAttributedString.Key.underlineStyle, .strokeWidth, .backgroundColor, .baselineOffset, .superscript].map { $0.rawValue as NSString }

    private let native: CTRun
    let count: Int
    let attributes: NSDictionary

    private init?(_ run: CTRun) {
        let count = CTRunGetGlyphCount(run)
        guard count > 0 else { return nil }
        native = run
        self.count = count
        attributes = CTRunGetAttributes(run) as NSDictionary
    }

    struct Runs: Sequence, IteratorProtocol {
        fileprivate var remaining: ArraySlice<CTRun>

        mutating func next() -> GPUIGlyphRun? {
            while let run = remaining.popFirst() {
                if let glyphs = GPUIGlyphRun(run) { return glyphs }
            }
            return nil
        }
    }

    static func runs(in line: CTLine) -> Runs {
        let runs = CTLineGetGlyphRuns(line) as? [CTRun] ?? []
        return Runs(remaining: runs[...])
    }

    var hasDelegate: Bool { attributes[Self.delegateKey] != nil }

    var hasUnsupportedAttributes: Bool {
        Self.plainAttributes.contains { attributes[$0] != nil }
    }

    var font: GPUIRasterFont? {
        guard let value = attributes[Self.fontKey], CFGetTypeID(value as CFTypeRef) == CTFontGetTypeID() else { return nil }
        return GPUIRasterFont(native: value as! CTFont)
    }

    var hasIdentityMatrix: Bool { CTRunGetTextMatrix(native).isIdentity }
    var usesContextColor: Bool { (attributes[Self.contextKey] as? Bool) == true }

    func copy(glyphs: inout [CGGlyph], positions: inout [CGPoint]) {
        let range = CFRange(location: 0, length: count)
        CTRunGetGlyphs(native, range, &glyphs)
        CTRunGetPositions(native, range, &positions)
    }
}

