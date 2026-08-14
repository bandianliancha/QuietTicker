#!/bin/zsh
set -euo pipefail

PROJECT_DIR="${0:A:h:h}"
APP_DIR="$PROJECT_DIR/dist/QuietTicker.app"
CONTENTS_DIR="$APP_DIR/Contents"

cd "$PROJECT_DIR"
mkdir -p "$PROJECT_DIR/.build/manual"
swiftc -O \
  "$PROJECT_DIR"/Sources/QuietTickerCore/*.swift \
  "$PROJECT_DIR"/Sources/QuietTickerApp/*.swift \
  -framework AppKit \
  -o "$PROJECT_DIR/.build/manual/QuietTicker"

if [[ "$APP_DIR" != "$PROJECT_DIR/dist/QuietTicker.app" ]]; then
  print -u2 "Unexpected app output path"
  exit 1
fi

rm -rf "$APP_DIR"
mkdir -p "$CONTENTS_DIR/MacOS" "$CONTENTS_DIR/Resources"
cp "$PROJECT_DIR/.build/manual/QuietTicker" "$CONTENTS_DIR/MacOS/QuietTicker"
cp "$PROJECT_DIR/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"
cp "$PROJECT_DIR/Resources/AppIcon.icns" "$CONTENTS_DIR/Resources/AppIcon.icns"
chmod +x "$CONTENTS_DIR/MacOS/QuietTicker"

if command -v codesign >/dev/null 2>&1; then
  codesign --force --deep --sign - "$APP_DIR"
fi

print "$APP_DIR"
