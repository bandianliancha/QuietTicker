#!/bin/zsh
set -euo pipefail

PROJECT_DIR="${0:A:h:h}"
OUTPUT="$PROJECT_DIR/docs/assets/quietticker-popover.png"

mkdir -p "$PROJECT_DIR/.build/manual" "$PROJECT_DIR/docs/assets"
swiftc \
  "$PROJECT_DIR/Sources/QuietTickerCore/MarketQuote.swift" \
  "$PROJECT_DIR/Sources/QuietTickerCore/PriceText.swift" \
  "$PROJECT_DIR/Sources/QuietTickerApp/DayRangeBarView.swift" \
  "$PROJECT_DIR/Sources/QuietTickerApp/QuoteHeaderView.swift" \
  "$PROJECT_DIR/scripts/PreviewRenderer/main.swift" \
  -framework AppKit \
  -o "$PROJECT_DIR/.build/manual/QuietTickerPreviewRenderer"

"$PROJECT_DIR/.build/manual/QuietTickerPreviewRenderer" "$OUTPUT"
