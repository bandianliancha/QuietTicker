#!/bin/zsh
set -euo pipefail

PROJECT_DIR="${0:A:h:h}"

"$PROJECT_DIR/scripts/check.sh"
"$PROJECT_DIR/scripts/build-app.sh" >/dev/null
plutil -lint "$PROJECT_DIR/dist/QuietTicker.app/Contents/Info.plist"
codesign --verify --deep --strict "$PROJECT_DIR/dist/QuietTicker.app"
test -f "$PROJECT_DIR/dist/QuietTicker.app/Contents/Resources/AppIcon.icns"

print "QuietTicker verification passed"
