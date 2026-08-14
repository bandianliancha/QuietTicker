import AppKit
#if canImport(QuietTickerCore)
import QuietTickerCore
#endif

final class QuoteHeaderView: NSView {
    private let titleLabel = NSTextField(labelWithString: "BTC/USDT 永续")
    private let openLabel = NSTextField(labelWithString: "开 --")
    private let priceLabel = NSTextField(labelWithString: "--")
    private let rangeBar = DayRangeBarView()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        titleLabel.font = .systemFont(ofSize: 12, weight: .medium)
        titleLabel.textColor = .secondaryLabelColor
        openLabel.font = .monospacedDigitSystemFont(ofSize: 10.5, weight: .regular)
        openLabel.textColor = .tertiaryLabelColor
        priceLabel.font = .monospacedDigitSystemFont(ofSize: 27, weight: .bold)

        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let topRow = NSStackView(views: [titleLabel, spacer, openLabel])
        topRow.orientation = .horizontal
        topRow.alignment = .centerY
        topRow.spacing = 8

        let stack = NSStackView(views: [topRow, priceLabel, rangeBar])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 3
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            rangeBar.widthAnchor.constraint(equalToConstant: 274),
            rangeBar.heightAnchor.constraint(equalToConstant: 42),
            topRow.widthAnchor.constraint(equalToConstant: 274),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 18),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -18),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func update(with quote: MarketQuote) {
        titleLabel.stringValue = quote.symbol
        openLabel.stringValue = "开 \(PriceText.price(quote.open24h))"
        priceLabel.stringValue = "$\(PriceText.price(quote.price))"
        rangeBar.update(price: quote.price, open: quote.open24h, low: quote.low24h, high: quote.high24h, changePercent: quote.changePercent)
    }

    func update(error _: String) {
        priceLabel.stringValue = "暂时离线"
        openLabel.stringValue = "开 --"
        rangeBar.reset(message: "自动重连中")
    }

    func prepareForSwitch(symbol: String) {
        titleLabel.stringValue = symbol
        openLabel.stringValue = "开 --"
        priceLabel.stringValue = "--"
        rangeBar.reset(message: "正在连接 OKX…")
    }
}
