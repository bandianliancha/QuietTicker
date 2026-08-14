<p align="center">
  <img src="Resources/AppIcon-1024.png" width="128" height="128" alt="QuietTicker app icon">
</p>

<h1 align="center">QuietTicker</h1>

<p align="center">A quiet, native macOS menu bar ticker for BTC and ETH perpetuals.</p>

<p align="center"><a href="README.zh-CN.md">简体中文</a></p>

QuietTicker keeps the selected contract's integer price in the menu bar and reveals a compact 24-hour range view on demand. It uses the public OKX WebSocket feed, needs no account or API key, and has no Dock icon.

<p align="center">
  <img src="docs/assets/quietticker-popover.png" width="420" alt="QuietTicker showing BTC/USD price and its 24-hour range">
</p>

<p align="center"><sub>Preview rendered from the current AppKit views. Prices are illustrative.</sub></p>

## Highlights

- BTC and ETH perpetuals in USDT-margined and coin-margined variants
- Integer-only 14 pt menu bar price with a native, vertically aligned display
- 24h low/high range, opening-price marker, current-price marker, and change percentage
- Remembers the selected contract
- Coalesces UI updates to at most once per second to reduce CPU use
- Automatic reconnect with exponential backoff, stale-quote watchdog, and sleep/wake recovery
- No analytics, ads, account, or API key
- Native AppKit implementation with no third-party runtime dependencies

## Requirements

- macOS 11 or later
- Apple Command Line Tools or Xcode
- Network access to the OKX public WebSocket endpoint

## Build

```bash
git clone https://github.com/bandianliancha/QuietTicker.git
cd QuietTicker
./scripts/build-app.sh
open dist/QuietTicker.app
```

The build script produces an ad-hoc-signed app at `dist/QuietTicker.app`. On first launch, macOS may ask you to confirm opening an app downloaded outside the App Store.

## Verify

Run the deterministic parser/formatter checks and build verification:

```bash
./scripts/verify.sh
```

The live check is separate because it requires network access:

```bash
./scripts/check-live.sh BTC-USDT-SWAP
```

If your Swift toolchain includes XCTest, you can also run `swift test`.

Regenerate the README preview after changing the menu UI with `./scripts/render-readme-preview.sh`.

## Install

Move `QuietTicker.app` to `/Applications`, then launch it. To start it automatically, add QuietTicker in **System Settings → General → Login Items**.

## How it works

QuietTicker subscribes to the selected instrument's `tickers` channel at `wss://ws.okx.com:8443/ws/v5/public`. Incoming messages are parsed off the main thread; only the latest quote is delivered to the UI at a maximum rate of 1 Hz.

See [Privacy](PRIVACY.md), [Security](SECURITY.md), and [Contributing](CONTRIBUTING.md) for project policies.

## Disclaimer

Market data is for informational purposes only and is not financial advice. QuietTicker is an independent project and is not affiliated with, endorsed by, or sponsored by OKX. OKX and related names are trademarks of their respective owners.

## License

QuietTicker is available under the [MIT License](LICENSE).
