#!/bin/zsh
set -euo pipefail

PROJECT_DIR="${0:A:h:h}"
VERSION=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$PROJECT_DIR/Resources/Info.plist")
ARCHIVE="$PROJECT_DIR/dist/QuietTicker-v${VERSION}-macOS.zip"

"$PROJECT_DIR/scripts/build-app.sh" >/dev/null
rm -f "$ARCHIVE" "$ARCHIVE.sha256"
ditto -c -k --norsrc --keepParent "$PROJECT_DIR/dist/QuietTicker.app" "$ARCHIVE"
shasum -a 256 "$ARCHIVE" > "$ARCHIVE.sha256"

print "$ARCHIVE"
print "$ARCHIVE.sha256"
