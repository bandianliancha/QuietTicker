import AppKit

final class PreviewCanvasView: NSView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.cornerRadius = 14
        layer?.masksToBounds = true
        layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor

        let header = QuoteHeaderView(frame: NSRect(x: 0, y: 90, width: 310, height: 120))
        header.update(with: MarketQuote(
            symbol: "BTC/USD 永续",
            price: 62_828.3,
            open24h: 63_752.8,
            changePercent: -1.45,
            high24h: 63_908.5,
            low24h: 62_750.2,
            provider: "OKX WebSocket",
            timestamp: Date()
        ))
        addSubview(header)

        addSubview(makeLabel("切换合约", frame: NSRect(x: 16, y: 56, width: 220, height: 22)))
        addSubview(makeLabel("›", frame: NSRect(x: 278, y: 54, width: 16, height: 26), size: 26))
        addSubview(makeLabel("退出 QuietTicker", frame: NSRect(x: 16, y: 13, width: 220, height: 22)))

        let shortcut = makeLabel("⌘ Q", frame: NSRect(x: 250, y: 13, width: 44, height: 22), size: 13)
        shortcut.textColor = .tertiaryLabelColor
        shortcut.alignment = .right
        addSubview(shortcut)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        NSColor.separatorColor.withAlphaComponent(0.55).setFill()
        NSRect(x: 16, y: 89, width: 278, height: 1).fill()
        NSRect(x: 16, y: 44, width: 278, height: 1).fill()

        NSColor.separatorColor.withAlphaComponent(0.8).setStroke()
        let border = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 14, yRadius: 14)
        border.lineWidth = 1
        border.stroke()
    }

    private func makeLabel(_ text: String, frame: NSRect, size: CGFloat = 14) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.frame = frame
        label.font = .systemFont(ofSize: size, weight: .regular)
        label.textColor = .labelColor
        return label
    }
}

guard CommandLine.arguments.count == 2 else {
    fputs("Usage: PreviewRenderer OUTPUT_PATH\n", stderr)
    exit(2)
}

let outputURL = URL(fileURLWithPath: CommandLine.arguments[1])
let view = PreviewCanvasView(frame: NSRect(x: 0, y: 0, width: 310, height: 210))
view.appearance = NSAppearance(named: .aqua)
view.layoutSubtreeIfNeeded()

guard let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: 620,
    pixelsHigh: 420,
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
) else {
    fputs("Unable to allocate preview bitmap\n", stderr)
    exit(1)
}

bitmap.size = view.bounds.size
view.cacheDisplay(in: view.bounds, to: bitmap)
guard let png = bitmap.representation(using: .png, properties: [:]) else {
    fputs("Unable to encode preview PNG\n", stderr)
    exit(1)
}

try FileManager.default.createDirectory(at: outputURL.deletingLastPathComponent(), withIntermediateDirectories: true)
try png.write(to: outputURL)
print(outputURL.path)
