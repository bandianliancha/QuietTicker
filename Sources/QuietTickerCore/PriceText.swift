import Foundation

public enum PriceText {
    public static func price(_ value: Double, compact: Bool = false) -> String {
        let formatter: NumberFormatter
        if compact {
            formatter = compactFormatter
        } else if value >= 1_000 {
            formatter = largePriceFormatter
        } else if value >= 1 {
            formatter = regularPriceFormatter
        } else {
            formatter = smallPriceFormatter
        }
        return formatter.string(from: NSNumber(value: value))
            ?? String(format: compact ? "%.0f" : "%.1f", value)
    }

    public static func percent(_ value: Double) -> String {
        let arrow = value > 0 ? "▲" : value < 0 ? "▼" : "•"
        return String(format: "%+.2f%% %@", value, arrow)
    }

    public static func compactPercent(_ value: Double) -> String {
        String(format: "%+.2f%%", value)
    }

    private static let compactFormatter = makeFormatter(grouped: false, minimum: 0, maximum: 0)
    private static let largePriceFormatter = makeFormatter(grouped: true, minimum: 1, maximum: 1)
    private static let regularPriceFormatter = makeFormatter(grouped: true, minimum: 2, maximum: 2)
    private static let smallPriceFormatter = makeFormatter(grouped: true, minimum: 2, maximum: 6)

    private static func makeFormatter(grouped: Bool, minimum: Int, maximum: Int) -> NumberFormatter {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.usesGroupingSeparator = grouped
        formatter.groupingSeparator = ","
        formatter.groupingSize = 3
        formatter.secondaryGroupingSize = 3
        formatter.minimumFractionDigits = minimum
        formatter.maximumFractionDigits = maximum
        return formatter
    }
}
