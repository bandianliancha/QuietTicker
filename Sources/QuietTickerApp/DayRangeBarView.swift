import AppKit
#if canImport(QuietTickerCore)
import QuietTickerCore
#endif

final class DayRangeBarView: NSView {
    private static let changeFont = NSFont.monospacedDigitSystemFont(ofSize: 11.5, weight: .semibold)
    private static let valueFont = NSFont.monospacedDigitSystemFont(ofSize: 10.5, weight: .regular)
    private var position: CGFloat?
    private var openPosition: CGFloat?
    private var changeText = "正在连接 OKX…"
    private var lowText = "低 --"
    private var highText = "高 --"
    private var accentColor = NSColor.secondaryLabelColor

    override var isOpaque: Bool { false }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func update(price: Double, open: Double, low: Double, high: Double, changePercent: Double) {
        guard high > low else { reset(); return }
        let value = (price - low) / (high - low)
        let clampedPosition = CGFloat(min(max(value, 0), 1))
        let clampedOpenPosition = CGFloat(min(max((open - low) / (high - low), 0), 1))
        position = clampedPosition
        openPosition = clampedOpenPosition
        changeText = PriceText.compactPercent(changePercent)
        lowText = "低 \(PriceText.price(low))"
        highText = "高 \(PriceText.price(high))"
        accentColor = changePercent > 0 ? .systemGreen : changePercent < 0 ? .systemRed : .secondaryLabelColor
        toolTip = "当前价位于区间的 \(Int((clampedPosition * 100).rounded()))% · 开盘 \(PriceText.price(open))，位于 \(Int((clampedOpenPosition * 100).rounded()))%"
        needsDisplay = true
    }

    func reset(message: String = "正在连接 OKX…") {
        position = nil
        openPosition = nil
        changeText = message
        lowText = "低 --"
        highText = "高 --"
        accentColor = .secondaryLabelColor
        toolTip = nil
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        guard bounds.width > 8, bounds.height > 8 else { return }
        let track = NSRect(x: 1, y: 18, width: bounds.width - 2, height: 1.5)
        NSColor.separatorColor.withAlphaComponent(0.32).setFill()
        NSBezierPath(roundedRect: track, xRadius: 1, yRadius: 1).fill()
        NSColor.secondaryLabelColor.withAlphaComponent(0.65).setFill()
        NSBezierPath(ovalIn: NSRect(x: track.minX - 1.5, y: track.midY - 1.5, width: 3, height: 3)).fill()
        NSBezierPath(ovalIn: NSRect(x: track.maxX - 1.5, y: track.midY - 1.5, width: 3, height: 3)).fill()

        let openX = openPosition.map { track.minX + track.width * $0 }
        let currentX = position.map { track.minX + track.width * $0 }
        drawMovement(from: openX, to: currentX, track: track)
        drawOpenMarker(at: openX, track: track)
        drawCurrentMarker(at: currentX, track: track)
        drawValue(lowText, leftAligned: true)
        drawValue(highText, leftAligned: false)
    }

    private func drawMovement(from openX: CGFloat?, to currentX: CGFloat?, track: NSRect) {
        guard let openX = openX, let currentX = currentX else { return }
        let start = min(openX, currentX)
        let width = abs(currentX - openX)
        guard width > 0.5 else { return }
        let movement = NSRect(x: start, y: track.midY - 1.25, width: width, height: 2.5)
        accentColor.withAlphaComponent(0.82).setFill()
        NSBezierPath(roundedRect: movement, xRadius: 1.25, yRadius: 1.25).fill()
    }

    private func drawOpenMarker(at openX: CGFloat?, track: NSRect) {
        guard let openX = openX else { return }
        let diamond = NSBezierPath()
        diamond.move(to: NSPoint(x: openX, y: track.midY + 4))
        diamond.line(to: NSPoint(x: openX + 4, y: track.midY))
        diamond.line(to: NSPoint(x: openX, y: track.midY - 4))
        diamond.line(to: NSPoint(x: openX - 4, y: track.midY))
        diamond.close()
        NSColor.controlBackgroundColor.setFill()
        diamond.fill()
        NSColor.secondaryLabelColor.setStroke()
        diamond.lineWidth = 1.25
        diamond.stroke()
    }

    private func drawCurrentMarker(at currentX: CGFloat?, track: NSRect) {
        guard let centerX = currentX else { drawChangeText(at: 0, centered: false); return }
        let marker = NSRect(x: centerX - 3.5, y: track.midY - 3.5, width: 7, height: 7)
        accentColor.setFill()
        NSBezierPath(ovalIn: marker).fill()
        drawChangeText(at: centerX, centered: true)
    }

    private func drawChangeText(at centerX: CGFloat, centered: Bool) {
        let change = NSAttributedString(string: changeText, attributes: [.font: Self.changeFont, .foregroundColor: accentColor])
        let width = change.size().width
        let proposedX = centered ? centerX - width / 2 : 0
        let x = min(max(proposedX, 0), bounds.width - width)
        change.draw(at: NSPoint(x: x, y: 27))
    }

    private func drawValue(_ text: String, leftAligned: Bool) {
        let value = NSAttributedString(string: text, attributes: [.font: Self.valueFont, .foregroundColor: NSColor.tertiaryLabelColor])
        let width = value.size().width
        value.draw(at: NSPoint(x: leftAligned ? 0 : bounds.width - width, y: 0))
    }
}
