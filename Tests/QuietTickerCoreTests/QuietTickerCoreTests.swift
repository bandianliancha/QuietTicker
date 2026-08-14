import Foundation
import XCTest
@testable import QuietTickerCore

final class QuietTickerCoreTests: XCTestCase {
    func testPriceFormatting() {
        XCTAssertEqual(PriceText.price(63_298.12), "63,298.1")
        XCTAssertEqual(PriceText.price(63_298.12, compact: true), "63298")
        XCTAssertEqual(PriceText.price(0.1234567), "0.123457")
        XCTAssertEqual(PriceText.percent(1.239), "+1.24% ▲")
        XCTAssertEqual(PriceText.percent(-0.231), "-0.23% ▼")
        XCTAssertEqual(PriceText.compactPercent(-1.451), "-1.45%")
    }

    func testParsesUSDTMarginedTicker() throws {
        let quote = try parseTicker(
            instrument: "BTC-USDT-SWAP",
            last: "63298.1",
            open: "63444.0",
            high: "65000",
            low: "62000"
        )

        XCTAssertEqual(quote?.symbol, "BTC/USDT 永续")
        XCTAssertEqual(quote?.price, 63_298.1)
        XCTAssertEqual(quote?.open24h, 63_444)
        XCTAssertEqual(quote?.provider, "OKX WebSocket")
        XCTAssertEqual(quote?.changePercent ?? 0, -0.229958, accuracy: 0.0001)
    }

    func testParsesCoinMarginedTicker() throws {
        let quote = try parseTicker(
            instrument: "ETH-USD-SWAP",
            last: "4500.2",
            open: "4400",
            high: "4600",
            low: "4300"
        )

        XCTAssertEqual(quote?.symbol, "ETH/USD 永续")
        XCTAssertEqual(quote?.price, 4500.2)
    }

    func testSubscriptionAcknowledgementDoesNotCreateQuote() throws {
        let payload = Data("""
        {"id":"quietticker","event":"subscribe","arg":{"channel":"tickers","instId":"BTC-USDT-SWAP"},"connId":"abc"}
        """.utf8)

        XCTAssertNil(try OKXWebSocketClient.parseQuote(from: payload))
    }

    func testRejectsZeroOpenPrice() {
        let payload = Data("""
        {"arg":{"channel":"tickers","instId":"BTC-USDT-SWAP"},"data":[{"last":"63298.1","open24h":"0","high24h":"65000","low24h":"62000","ts":"1786675200000"}]}
        """.utf8)

        XCTAssertThrowsError(try OKXWebSocketClient.parseQuote(from: payload))
    }

    private func parseTicker(
        instrument: String,
        last: String,
        open: String,
        high: String,
        low: String
    ) throws -> MarketQuote? {
        let payload = Data("""
        {"arg":{"channel":"tickers","instId":"\(instrument)"},"data":[{"last":"\(last)","open24h":"\(open)","high24h":"\(high)","low24h":"\(low)","ts":"1786675200000"}]}
        """.utf8)
        return try OKXWebSocketClient.parseQuote(from: payload)
    }
}
