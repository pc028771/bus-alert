# Bus Alert 開發指南

Auto-generated from feature plans. Last updated: 2025-02-07

## 專案概述

公車進站提醒 App，支援 iOS 與 WatchOS 平台，提供進站提醒通知、趕車倒數模式、提醒設定管理等功能。

## 技術堆疊

| 項目 | 技術 |
|------|------|
| 語言 | Swift 5.9+ |
| UI 框架 | SwiftUI |
| 目標平台 | iOS 17.0+, watchOS 10.0+ |
| 資料來源 | TDX API |
| 同步機制 | iCloud (NSUbiquitousKeyValueStore) |
| 測試框架 | XCTest, XCUITest |

## 專案結構

```text
BusAlert/
├── BusAlertApp/          # iOS App
│   ├── App/              # App 進入點
│   ├── Models/           # 資料模型
│   ├── Services/         # 服務層 (TDX, 通知, 定位, 語音)
│   ├── ViewModels/       # 視圖模型
│   ├── Views/            # SwiftUI 視圖
│   └── Utilities/        # 工具類 (趕路建議計算)
├── BusAlertWatch/        # WatchOS App
├── BusAlertKit/          # 共享模組
└── BusAlertTests/        # 測試
    ├── UnitTests/
    ├── IntegrationTests/
    └── UITests/
```

## 主要功能

1. **進站提醒通知** (P1) - 公車抵達前 N 站時以震動/通知/語音提醒
2. **趕車倒數模式** (P2) - 顯示公車位置、預計到達時間、距離、趕路建議
3. **提醒設定管理** (P3) - 儲存常用提醒，iCloud 跨裝置同步

## 開發指令

```bash
# 建置
xcodebuild -scheme BusAlert -configuration Debug

# 測試
xcodebuild test -scheme BusAlert -destination 'platform=iOS Simulator,name=iPhone 15'

# Lint
swiftlint
```

## 程式碼風格

- 遵循 Swift API Design Guidelines
- 使用 SwiftLint 進行程式碼檢查
- 變數/函數命名使用 camelCase
- 型別命名使用 PascalCase
- 程式碼註解使用英文

## 文件規範

- 規格文件以繁體中文 (zh-TW) 撰寫
- commit message 使用英文
- 技術文件位於 `specs/001-bus-arrival-alert/`

## 相關文件

- [功能規格](specs/001-bus-arrival-alert/spec.md)
- [實作計畫](specs/001-bus-arrival-alert/plan.md)
- [資料模型](specs/001-bus-arrival-alert/data-model.md)
- [TDX API 契約](specs/001-bus-arrival-alert/contracts/tdx-api.md)
- [快速開始](specs/001-bus-arrival-alert/quickstart.md)

<!-- MANUAL ADDITIONS START -->
<!-- MANUAL ADDITIONS END -->

## Active Technologies
- Python 3.11+（後端）、Swift 5.9+（App 端） (002-fastapi-backend)
- AWS ElastiCache (Redis) 快取 TDX 資料；App 端 iCloud (NSUbiquitousKeyValueStore) 儲存提醒設定 (002-fastapi-backend)

## Recent Changes
- 002-fastapi-backend: Added Python 3.11+（後端）、Swift 5.9+（App 端）
