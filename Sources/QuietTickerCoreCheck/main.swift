#if canImport(QuietTickerCore)
import QuietTickerCore
#endif
import Foundation

private enum CheckError: Error {
    case failed(String)
}

private func expect(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    if !condition() { throw CheckError.failed(message) }
}

do {
    try expect(PriceText.price(63_298.12) == "63,298.1", "分组价格格式错误")
    try expect(PriceText.price(63_298.12, compact: true) == "63298", "紧凑价格格式错误")
    try expect(PriceText.price(0.1234567) == "0.123457", "小数价格格式错误")
    try expect(PriceText.percent(1.239) == "+1.24% ▲", "上涨格式错误")
    try expect(PriceText.percent(-0.231) == "-0.23% ▼", "下跌格式错误")
    try expect(PriceText.compactPercent(-1.451) == "-1.45%", "紧凑涨跌格式错误")

    let tickerPayload = Data("""
    {"arg":{"channel":"tickers","instId":"BTC-USDT-SWAP"},"data":[{"last":"63298.1","open24h":"63444.0","high24h":"65000","low24h":"62000","ts":"1786675200000"}]}
    """.utf8)
    let quote = try OKXWebSocketClient.parseQuote(from: tickerPayload)
    try expect(quote?.symbol == "BTC/USDT 永续", "交易对解析错误")
    try expect(quote?.price == 63298.1, "最新价解析错误")
    try expect(quote?.open24h == 63444.0, "24h 开盘价解析错误")
    try expect(quote?.provider == "OKX WebSocket", "数据源解析错误")
    try expect(abs((quote?.changePercent ?? 0) - -0.229958) < 0.0001, "涨跌幅计算错误")

    let ethTickerPayload = Data("""
    {"arg":{"channel":"tickers","instId":"ETH-USDT-SWAP"},"data":[{"instId":"ETH-USDT-SWAP","last":"4500.2","open24h":"4400","high24h":"4600","low24h":"4300","ts":"1786675200000"}]}
    """.utf8)
    let ethQuote = try OKXWebSocketClient.parseQuote(from: ethTickerPayload)
    try expect(ethQuote?.symbol == "ETH/USDT 永续", "切换币种后的交易对解析错误")
    try expect(ethQuote?.price == 4500.2, "切换币种后的最新价解析错误")

    let inverseTickerPayload = Data("""
    {"arg":{"channel":"tickers","instId":"BTC-USD-SWAP"},"data":[{"instId":"BTC-USD-SWAP","last":"63300","open24h":"63000","high24h":"64000","low24h":"62000","ts":"1786675200000"}]}
    """.utf8)
    let inverseQuote = try OKXWebSocketClient.parseQuote(from: inverseTickerPayload)
    try expect(inverseQuote?.symbol == "BTC/USD 永续", "币本位交易对解析错误")
    try expect(inverseQuote?.price == 63300, "币本位最新价解析错误")

    let ackPayload = Data("""
    {"id":"quietticker","event":"subscribe","arg":{"channel":"tickers","instId":"BTC-USDT-SWAP"},"connId":"abc"}
    """.utf8)
    let acknowledgementQuote = try OKXWebSocketClient.parseQuote(from: ackPayload)
    try expect(acknowledgementQuote == nil, "订阅确认不应生成行情")
    print("QuietTickerCoreCheck: all checks passed")
} catch {
    fputs("QuietTickerCoreCheck failed: \(error)\n", stderr)
    exit(1)
}
