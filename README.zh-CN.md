<p align="center">
  <img src="Resources/AppIcon-1024.png" width="128" height="128" alt="QuietTicker 应用图标">
</p>

<h1 align="center">QuietTicker</h1>

<p align="center">安静、轻量的 macOS 原生 BTC / ETH 永续合约菜单栏行情。</p>

<p align="center"><a href="README.md">English</a></p>

QuietTicker 在菜单栏中只保留所选合约的整数价格，点开后显示紧凑的 24 小时区间。应用使用 OKX 公共 WebSocket 行情，无需账号或 API Key，也不会显示 Dock 图标。

<p align="center">
  <img src="docs/assets/quietticker-popover.png" width="420" alt="QuietTicker 显示 BTC/USD 价格与 24 小时区间">
</p>

<p align="center"><sub>由当前 AppKit 界面代码直接渲染，图中价格仅作展示。</sub></p>

## 功能

- 支持 BTC、ETH 的 USDT 本位与币本位永续合约
- 菜单栏仅显示 14 pt 整数价格，并针对垂直居中单独绘制
- 展开后显示 24h 最低、最高、开盘位置、当前位置和涨跌幅
- 自动记住上次选择的合约
- 界面最多每秒刷新一次，降低 CPU 占用和耗电
- 指数退避自动重连、15 秒行情失活检测、睡眠唤醒恢复
- 无统计、无广告、无需账号、无需 API Key
- 原生 AppKit 实现，无第三方运行时依赖

## 环境要求

- macOS 11 或更高版本
- Apple Command Line Tools 或 Xcode
- 能访问 OKX 公共 WebSocket 服务

## 构建

```bash
git clone https://github.com/bandianliancha/QuietTicker.git
cd QuietTicker
./scripts/build-app.sh
open dist/QuietTicker.app
```

构建结果位于 `dist/QuietTicker.app`，使用本机临时签名。首次打开从 GitHub 下载的版本时，macOS 可能要求确认。

## 验证

运行本地解析检查和应用构建验证：

```bash
./scripts/verify.sh
```

需要联网的 OKX 实盘检查单独执行：

```bash
./scripts/check-live.sh BTC-USDT-SWAP
```

如果 Swift 工具链包含 XCTest，也可以运行 `swift test`。

修改菜单界面后，可运行 `./scripts/render-readme-preview.sh` 重新生成 README 效果图。

## 安装与自启动

将 `QuietTicker.app` 移到 `/Applications` 后运行。需要开机自启动时，在“系统设置 → 通用 → 登录项”中添加 QuietTicker。

应用只连接 `wss://ws.okx.com:8443/ws/v5/public` 的公共行情频道。详细说明见[隐私](PRIVACY.md)、[安全](SECURITY.md)和[贡献指南](CONTRIBUTING.md)。

## 免责声明

行情仅用于信息展示，不构成投资建议。QuietTicker 是独立项目，与 OKX 不存在隶属、认可或赞助关系；相关名称和商标归各自权利人所有。

## 许可

项目使用 [MIT License](LICENSE) 开源。
