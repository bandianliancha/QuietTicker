# Contributing

Thanks for helping improve QuietTicker.

## Before opening a change

- Keep the product focused on BTC and ETH perpetual market visibility.
- Preserve the low-resource menu bar experience and native macOS behavior.
- Open an issue before large UI, data-source, or architecture changes.
- Never commit credentials, private endpoints, or user data.

## Development workflow

1. Fork the repository and create a focused branch.
2. Make the smallest coherent change.
3. Run `./scripts/verify.sh`.
4. Run `swift test` when XCTest is available.
5. For WebSocket changes, run `./scripts/check-live.sh BTC-USDT-SWAP` and mention the result in the pull request.

Pull requests should describe the user-facing behavior, verification performed, and any performance impact. Include a screenshot for visible UI changes.

By contributing, you agree that your contribution is licensed under the project's MIT License.
