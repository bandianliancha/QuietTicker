import Foundation

public struct MarketQuote: Equatable {
    public let symbol: String
    public let price: Double
    public let open24h: Double
    public let changePercent: Double
    public let high24h: Double
    public let low24h: Double
    public let provider: String
    public let timestamp: Date

    public init(
        symbol: String,
        price: Double,
        open24h: Double,
        changePercent: Double,
        high24h: Double,
        low24h: Double,
        provider: String,
        timestamp: Date
    ) {
        self.symbol = symbol
        self.price = price
        self.open24h = open24h
        self.changePercent = changePercent
        self.high24h = high24h
        self.low24h = low24h
        self.provider = provider
        self.timestamp = timestamp
    }
}

public enum MarketDataError: LocalizedError {
    case invalidResponse
    case httpStatus(Int)
    case invalidPayload(String)
    case allProvidersFailed([String])

    public var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "行情服务返回了无效响应"
        case .httpStatus(let code):
            return "行情服务 HTTP 状态码：\(code)"
        case .invalidPayload(let provider):
            return "无法解析 \(provider) 行情"
        case .allProvidersFailed(let messages):
            return messages.joined(separator: "；")
        }
    }
}
