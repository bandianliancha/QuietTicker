import AppKit

final class CompactStatusView: NSView {
    private static let font = NSFont.monospacedDigitSystemFont(ofSize: 14, weight: .medium)
    private var text = "--"
    private var textColor = NSColor.secondaryLabelColor

    var preferredWidth: CGFloat {
        let width = (text as NSString).size(withAttributes: [.font: Self.font]).width
        return max(42, ceil(width) + 12)
    }

    override var isOpaque: Bool { false }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }

    func update(text: String, color: NSColor) {
        guard text != self.text || !textColor.isEqual(color) else { return }
        self.text = text
        textColor = color
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        guard bounds.width > 0, bounds.height > 0 else { return }
        let attributed = NSAttributedString(string: text, attributes: [.font: Self.font, .foregroundColor: textColor])
        let textSize = attributed.size()
        let x = ((bounds.width - textSize.width) / 2 * 2).rounded() / 2
        let rawY = bounds.midY + Self.font.descender - Self.font.capHeight / 2
        let y = (rawY * 2).rounded() / 2
        attributed.draw(at: NSPoint(x: x, y: y))
    }
}
