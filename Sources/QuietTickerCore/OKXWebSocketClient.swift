import Foundation

public final class OKXWebSocketClient {
    public enum ConnectionState: Equatable {
        case disconnected
        case connecting
        case connected
        case reconnecting(after: Int)
        case failed(String)
    }

    public var onQuote: ((MarketQuote) -> Void)?
    public var onStateChange: ((ConnectionState) -> Void)?

    private let endpoint = URL(string: "wss://ws.okx.com:8443/ws/v5/public")!
    private let queue = DispatchQueue(label: "app.quietticker.websocket", qos: .utility)
    private let session: URLSession
    private let decoder = JSONDecoder()
    private var task: URLSessionWebSocketTask?
    private var reconnectWorkItem: DispatchWorkItem?
    private var heartbeatTimer: DispatchSourceTimer?
    private var quoteWatchdogTimer: DispatchSourceTimer?
    private var quoteDeliveryWorkItem: DispatchWorkItem?
    private var pendingQuote: MarketQuote?
    private var lastQuoteDeliveredAt = Date.distantPast
    private var lastQuoteReceivedAt = Date.distantPast
    private var lastEmittedState: ConnectionState?
    private var generation = 0
    private var retryAttempt = 0
    private var shouldReconnect = true
    private var instrumentID: String

    public init(instrumentID: String = "BTC-USDT-SWAP") {
        self.instrumentID = instrumentID
        let configuration = URLSessionConfiguration.ephemeral
        configuration.waitsForConnectivity = true
        configuration.timeoutIntervalForRequest = 15
        session = URLSession(configuration: configuration)
    }

    deinit {
        task?.cancel(with: .goingAway, reason: nil)
        heartbeatTimer?.cancel()
        quoteWatchdogTimer?.cancel()
        reconnectWorkItem?.cancel()
        quoteDeliveryWorkItem?.cancel()
        session.invalidateAndCancel()
    }

    public func connect() {
        queue.async { [weak self] in
            guard let self = self else { return }
            self.shouldReconnect = true
            self.retryAttempt = 0
            self.startConnection()
        }
    }

    public func reconnectNow() {
        queue.async { [weak self] in
            guard let self = self else { return }
            self.shouldReconnect = true
            self.retryAttempt = 0
            self.reconnectWorkItem?.cancel()
            self.startConnection()
        }
    }

    public func switchInstrument(to instrumentID: String) {
        queue.async { [weak self] in
            guard let self = self else { return }
            self.instrumentID = instrumentID
            self.shouldReconnect = true
            self.retryAttempt = 0
            self.reconnectWorkItem?.cancel()
            self.startConnection()
        }
    }

    public func disconnect() {
        queue.async { [weak self] in
            guard let self = self else { return }
            self.shouldReconnect = false
            self.generation += 1
            self.reconnectWorkItem?.cancel()
            self.stopHeartbeat()
            self.stopQuoteWatchdog()
            self.cancelPendingQuoteDelivery()
            self.task?.cancel(with: .goingAway, reason: nil)
            self.task = nil
            self.emitState(.disconnected)
        }
    }

    private func startConnection() {
        generation += 1
        let activeGeneration = generation
        reconnectWorkItem?.cancel()
        stopHeartbeat()
        stopQuoteWatchdog()
        cancelPendingQuoteDelivery()
        task?.cancel(with: .goingAway, reason: nil)

        emitState(retryAttempt == 0 ? .connecting : .reconnecting(after: reconnectDelay(for: retryAttempt)))
        let socket = session.webSocketTask(with: endpoint)
        task = socket
        socket.resume()
        receiveNext(on: socket, generation: activeGeneration)
        subscribe(on: socket, generation: activeGeneration)
        startHeartbeat(on: socket, generation: activeGeneration)
        startQuoteWatchdog(generation: activeGeneration)
    }

    private func subscribe(on socket: URLSessionWebSocketTask, generation: Int) {
        let payload = """
        {"id":"quietticker","op":"subscribe","args":[{"channel":"tickers","instId":"\(instrumentID)"}]}
        """
        socket.send(.string(payload)) { [weak self] error in
            guard let self = self, let error = error else { return }
            self.queue.async { self.handleFailure(error, generation: generation) }
        }
    }

    private func receiveNext(on socket: URLSessionWebSocketTask, generation: Int) {
        socket.receive { [weak self] result in
            guard let self = self else { return }
            self.queue.async {
                guard generation == self.generation, socket === self.task else { return }
                switch result {
                case .failure(let error):
                    self.handleFailure(error, generation: generation)
                case .success(let message):
                    self.handle(message)
                    self.receiveNext(on: socket, generation: generation)
                }
            }
        }
    }

    private func handle(_ message: URLSessionWebSocketTask.Message) {
        let data: Data
        switch message {
        case .string(let text):
            if text == "pong" { return }
            data = Data(text.utf8)
        case .data(let payload):
            data = payload
        @unknown default:
            return
        }

        do {
            let envelope = try decoder.decode(OKXSocketEnvelope.self, from: data)
            if envelope.event == "error" {
                throw MarketDataError.invalidPayload(envelope.msg ?? "OKX WebSocket")
            }
            if envelope.event == "subscribe" {
                retryAttempt = 0
                emitState(.connected)
                return
            }
            if let quote = try Self.quote(from: envelope) {
                retryAttempt = 0
                lastQuoteReceivedAt = Date()
                emitState(.connected)
                scheduleQuoteDelivery(quote)
            }
        } catch {
            emitState(.failed(error.localizedDescription))
        }
    }

    private func handleFailure(_ error: Error, generation: Int) {
        guard generation == self.generation, task != nil else { return }
        stopHeartbeat()
        stopQuoteWatchdog()
        task?.cancel(with: .goingAway, reason: nil)
        task = nil

        guard shouldReconnect else {
            emitState(.disconnected)
            return
        }

        retryAttempt = min(retryAttempt + 1, 6)
        let delay = reconnectDelay(for: retryAttempt)
        emitState(.reconnecting(after: delay))
        let item = DispatchWorkItem { [weak self] in self?.startConnection() }
        reconnectWorkItem = item
        queue.asyncAfter(deadline: .now() + .seconds(delay), execute: item)
    }

    private func startHeartbeat(on socket: URLSessionWebSocketTask, generation: Int) {
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now() + 20, repeating: 20)
        timer.setEventHandler { [weak self, weak socket] in
            guard let self = self, let socket = socket, generation == self.generation else { return }
            socket.send(.string("ping")) { [weak self] error in
                guard let self = self, let error = error else { return }
                self.queue.async { self.handleFailure(error, generation: generation) }
            }
        }
        heartbeatTimer = timer
        timer.resume()
    }

    private func stopHeartbeat() {
        heartbeatTimer?.cancel()
        heartbeatTimer = nil
    }

    private func startQuoteWatchdog(generation: Int) {
        lastQuoteReceivedAt = Date()
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now() + 5, repeating: 5, leeway: .seconds(1))
        timer.setEventHandler { [weak self] in
            guard let self = self,
                  generation == self.generation,
                  self.task != nil else { return }
            if Date().timeIntervalSince(self.lastQuoteReceivedAt) >= 15 {
                self.handleFailure(URLError(.timedOut), generation: generation)
            }
        }
        quoteWatchdogTimer = timer
        timer.resume()
    }

    private func stopQuoteWatchdog() {
        quoteWatchdogTimer?.cancel()
        quoteWatchdogTimer = nil
    }

    private func reconnectDelay(for attempt: Int) -> Int {
        min(Int(pow(2.0, Double(max(0, attempt - 1)))), 30)
    }

    private func scheduleQuoteDelivery(_ quote: MarketQuote) {
        pendingQuote = quote
        guard quoteDeliveryWorkItem == nil else { return }

        let interval: TimeInterval = 1
        let elapsed = Date().timeIntervalSince(lastQuoteDeliveredAt)
        if elapsed >= interval {
            deliverPendingQuote()
            return
        }

        let item = DispatchWorkItem { [weak self] in
            self?.quoteDeliveryWorkItem = nil
            self?.deliverPendingQuote()
        }
        quoteDeliveryWorkItem = item
        queue.asyncAfter(deadline: .now() + (interval - elapsed), execute: item)
    }

    private func deliverPendingQuote() {
        guard let quote = pendingQuote else { return }
        pendingQuote = nil
        lastQuoteDeliveredAt = Date()
        DispatchQueue.main.async { [weak self] in self?.onQuote?(quote) }
    }

    private func cancelPendingQuoteDelivery() {
        quoteDeliveryWorkItem?.cancel()
        quoteDeliveryWorkItem = nil
        pendingQuote = nil
        lastQuoteDeliveredAt = .distantPast
    }

    private func emitState(_ state: ConnectionState) {
        guard state != lastEmittedState else { return }
        lastEmittedState = state
        DispatchQueue.main.async { [weak self] in self?.onStateChange?(state) }
    }

    public static func parseQuote(from data: Data) throws -> MarketQuote? {
        try quote(from: JSONDecoder().decode(OKXSocketEnvelope.self, from: data))
    }

    private static func quote(from envelope: OKXSocketEnvelope) throws -> MarketQuote? {
        guard let ticker = envelope.data?.first else { return nil }
        guard
            let last = Double(ticker.last),
            let open = Double(ticker.open24h),
            let high = Double(ticker.high24h),
            let low = Double(ticker.low24h),
            open != 0
        else {
            throw MarketDataError.invalidPayload("OKX WebSocket")
        }
        let milliseconds = Double(ticker.ts) ?? Date().timeIntervalSince1970 * 1_000
        let instrumentID = ticker.instId ?? envelope.arg?.instId ?? "BTC-USDT-SWAP"
        return MarketQuote(
            symbol: displaySymbol(for: instrumentID),
            price: last,
            open24h: open,
            changePercent: (last - open) / open * 100,
            high24h: high,
            low24h: low,
            provider: "OKX WebSocket",
            timestamp: Date(timeIntervalSince1970: milliseconds / 1_000)
        )
    }

    private static func displaySymbol(for instrumentID: String) -> String {
        let parts = instrumentID.split(separator: "-")
        if parts.count >= 3, parts.last == "SWAP" {
            return "\(parts[0])/\(parts[1]) 永续"
        }
        return instrumentID.replacingOccurrences(of: "-", with: "/")
    }
}

private struct OKXSocketEnvelope: Decodable {
    let event: String?
    let code: String?
    let msg: String?
    let arg: OKXSocketArgument?
    let data: [OKXSocketTicker]?
}

private struct OKXSocketArgument: Decodable {
    let instId: String?
}

private struct OKXSocketTicker: Decodable {
    let instId: String?
    let last: String
    let open24h: String
    let high24h: String
    let low24h: String
    let ts: String
}
