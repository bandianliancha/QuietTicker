#if canImport(QuietTickerCore)
import QuietTickerCore
#endif
import Foundation

let instrumentID = CommandLine.arguments.dropFirst().first ?? "BTC-USDT-SWAP"
let client = OKXWebSocketClient(instrumentID: instrumentID)
var receivedQuote: MarketQuote?
var lastState = OKXWebSocketClient.ConnectionState.disconnected

client.onStateChange = { state in
    lastState = state
    print("OKX state: \(state)")
}
client.onQuote = { quote in
    receivedQuote = quote
    print("OKX quote: \(quote.symbol) \(quote.price) \(PriceText.percent(quote.changePercent))")
}
client.connect()

let deadline = Date().addingTimeInterval(15)
while receivedQuote == nil && Date() < deadline {
    RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.1))
}

client.disconnect()
if receivedQuote == nil {
    fputs("OKX WebSocket check timed out; last state: \(lastState)\n", stderr)
    exit(1)
}
print("QuietTickerSocketCheck: live quote received")
