#!/bin/zsh
set -euo pipefail

PROJECT_DIR="${0:A:h:h}"
mkdir -p "$PROJECT_DIR/.build/manual"
swiftc \
  "$PROJECT_DIR"/Sources/QuietTickerCore/*.swift \
  "$PROJECT_DIR/Sources/QuietTickerCoreCheck/main.swift" \
  -o "$PROJECT_DIR/.build/manual/QuietTickerCoreCheck"
"$PROJECT_DIR/.build/manual/QuietTickerCoreCheck"
