import AppKit
#if canImport(QuietTickerCore)
import QuietTickerCore
#endif

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private struct ContractOption {
        let title: String
        let instrumentID: String
    }

    private static let contractOptions = [
        ContractOption(title: "BTC · USDT 本位", instrumentID: "BTC-USDT-SWAP"),
        ContractOption(title: "BTC · 币本位", instrumentID: "BTC-USD-SWAP"),
        ContractOption(title: "ETH · USDT 本位", instrumentID: "ETH-USDT-SWAP"),
        ContractOption(title: "ETH · 币本位", instrumentID: "ETH-USD-SWAP")
    ]
    private static let instrumentDefaultsKey = "selectedInstrumentID"

    private var currentInstrumentID = UserDefaults.standard.string(forKey: instrumentDefaultsKey) ?? "BTC-USDT-SWAP"
    private lazy var socket = OKXWebSocketClient(instrumentID: currentInstrumentID)
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let compactStatusView = CompactStatusView()
    private let menu = NSMenu()
    private let headerView = QuoteHeaderView(frame: NSRect(x: 0, y: 0, width: 310, height: 120))
    private var contractMenuItems: [String: NSMenuItem] = [:]
    private var latestQuote: MarketQuote?
    private var isMenuOpen = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        configureStatusItem()
        configureMenu()
        configurePowerNotifications()
        socket.onQuote = { [weak self] quote in self?.receive(quote) }
        socket.onStateChange = { [weak self] state in self?.render(state) }
        socket.connect()
    }

    func applicationWillTerminate(_ notification: Notification) {
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        socket.disconnect()
    }

    private func configurePowerNotifications() {
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(self, selector: #selector(workspaceWillSleep(_:)), name: NSWorkspace.willSleepNotification, object: nil)
        center.addObserver(self, selector: #selector(workspaceDidWake(_:)), name: NSWorkspace.didWakeNotification, object: nil)
    }

    private func configureStatusItem() {
        guard let button = statusItem.button else { return }
        compactStatusView.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(compactStatusView)
        NSLayoutConstraint.activate([
            compactStatusView.leadingAnchor.constraint(equalTo: button.leadingAnchor),
            compactStatusView.trailingAnchor.constraint(equalTo: button.trailingAnchor),
            compactStatusView.topAnchor.constraint(equalTo: button.topAnchor),
            compactStatusView.bottomAnchor.constraint(equalTo: button.bottomAnchor)
        ])
        showStatusPlaceholder("--")
        button.toolTip = "QuietTicker 正在连接 OKX WebSocket"
        statusItem.isVisible = true
        statusItem.menu = menu
    }

    private func configureMenu() {
        menu.autoenablesItems = false
        menu.delegate = self

        let headerItem = NSMenuItem()
        headerItem.view = headerView
        menu.addItem(headerItem)
        menu.addItem(.separator())

        let contractItem = NSMenuItem(title: "切换合约", action: nil, keyEquivalent: "")
        let contractMenu = NSMenu()
        for option in Self.contractOptions {
            let item = menuItem(option.title, action: #selector(selectContract(_:)), key: "")
            item.representedObject = option.instrumentID
            contractMenu.addItem(item)
            contractMenuItems[option.instrumentID] = item
        }
        contractItem.submenu = contractMenu
        menu.addItem(contractItem)
        menu.addItem(.separator())
        menu.addItem(menuItem("退出 QuietTicker", action: #selector(quit), key: "q"))
        updateContractChecks()
    }

    private func menuItem(_ title: String, action: Selector, key: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    private func receive(_ quote: MarketQuote) {
        latestQuote = quote
        statusItem.button?.alphaValue = 1
        if isMenuOpen { headerView.update(with: quote) }
        statusItem.button?.toolTip = "\(quote.symbol)  \(PriceText.price(quote.price))  \(PriceText.percent(quote.changePercent))\nOKX WebSocket 实时行情"
        updateStatusTitle()
    }

    private func render(_ state: OKXWebSocketClient.ConnectionState) {
        switch state {
        case .disconnected:
            markLatestQuoteStale(reason: "连接已断开")
        case .connecting:
            markLatestQuoteStale(reason: "正在恢复实时行情")
        case .connected:
            break
        case .reconnecting(let seconds):
            markLatestQuoteStale(reason: "行情已暂停，\(seconds) 秒后自动重连")
            if latestQuote == nil { showStatusPlaceholder("…") }
        case .failed(let message):
            markLatestQuoteStale(reason: "行情数据异常")
            if latestQuote == nil, isMenuOpen { headerView.update(error: message) }
        }
    }

    private func markLatestQuoteStale(reason: String) {
        guard let quote = latestQuote else { return }
        statusItem.button?.alphaValue = 0.62
        statusItem.button?.toolTip = "\(quote.symbol)  \(PriceText.price(quote.price))\n\(reason)\n最后推送：\(Self.timeFormatter.string(from: quote.timestamp))"
    }

    private func updateStatusTitle() {
        guard let quote = latestQuote, let button = statusItem.button else { return }
        let price = PriceText.price(quote.price, compact: true)
        if button.attributedTitle.length != 0 { button.attributedTitle = NSAttributedString(string: "") }
        compactStatusView.update(text: price, color: .labelColor)
        compactStatusView.isHidden = false
        let preferredWidth = compactStatusView.preferredWidth
        if abs(statusItem.length - preferredWidth) > 0.5 { statusItem.length = preferredWidth }
    }

    private func showStatusPlaceholder(_ marker: String) {
        guard let button = statusItem.button else { return }
        if button.attributedTitle.length != 0 { button.attributedTitle = NSAttributedString(string: "") }
        compactStatusView.update(text: marker, color: .secondaryLabelColor)
        compactStatusView.isHidden = false
        let preferredWidth = compactStatusView.preferredWidth
        if abs(statusItem.length - preferredWidth) > 0.5 { statusItem.length = preferredWidth }
    }

    private var currentPairLabel: String {
        currentInstrumentID.split(separator: "-").prefix(2).joined(separator: "/")
    }

    private func updateContractChecks() {
        for (instrumentID, item) in contractMenuItems {
            item.state = instrumentID == currentInstrumentID ? .on : .off
        }
    }

    @objc private func workspaceWillSleep(_ notification: Notification) {
        markLatestQuoteStale(reason: "Mac 已进入睡眠")
        socket.disconnect()
    }

    @objc private func workspaceDidWake(_ notification: Notification) {
        markLatestQuoteStale(reason: "Mac 已唤醒，正在恢复行情")
        socket.reconnectNow()
    }

    @objc private func selectContract(_ sender: NSMenuItem) {
        guard let instrumentID = sender.representedObject as? String, instrumentID != currentInstrumentID else { return }
        currentInstrumentID = instrumentID
        UserDefaults.standard.set(instrumentID, forKey: Self.instrumentDefaultsKey)
        latestQuote = nil
        showStatusPlaceholder("…")
        statusItem.button?.toolTip = "\(currentPairLabel) 正在连接 OKX WebSocket"
        headerView.prepareForSwitch(symbol: "\(currentPairLabel) 永续")
        updateContractChecks()
        socket.switchInstrument(to: instrumentID)
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    func menuWillOpen(_ menu: NSMenu) {
        isMenuOpen = true
        if let quote = latestQuote { headerView.update(with: quote) }
        updateContractChecks()
    }

    func menuDidClose(_ menu: NSMenu) {
        isMenuOpen = false
    }

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter
    }()
}
