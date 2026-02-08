# 實作計畫：公車進站提醒

**分支**: `001-bus-arrival-alert` | **日期**: 2025-02-07 | **規格**: [spec.md](./spec.md)
**輸入**: 功能規格書 `/specs/001-bus-arrival-alert/spec.md`

## 摘要

建立公車進站提醒 App，支援 iOS 與 WatchOS 平台。核心功能包含：
1. **進站提醒通知** - 當公車抵達設定的提前站數時，以震動、通知、語音播報提醒使用者
2. **趕車倒數模式** - 顯示公車位置、預計到達時間、使用者與站牌距離、趕路建議
3. **提醒設定管理** - 儲存常用提醒設定，透過 iCloud 同步

技術方案採用 Swift/SwiftUI 原生開發，整合 TDX 公車動態 API，使用 iCloud 同步使用者資料，透過 Background App Refresh 與本機通知實現背景提醒。

## 技術背景

**語言/版本**: Swift 5.9+, SwiftUI
**主要依賴**:
- SwiftUI (UI 框架)
- Combine (響應式資料流)
- CoreLocation (定位服務)
- UserNotifications (本機通知)
- AVFoundation (語音播報)
- CloudKit / NSUbiquitousKeyValueStore (iCloud 同步)
- WatchConnectivity (iOS-WatchOS 通訊)

**儲存方案**:
- iCloud (NSUbiquitousKeyValueStore 或 CloudKit) - 使用者提醒設定同步
- UserDefaults - 本機快取與偏好設定

**測試框架**: XCTest, XCUITest

**目標平台**:
- iOS 17.0+ (iPhone)
- watchOS 10.0+ (Apple Watch)

**專案類型**: Mobile (iOS + WatchOS)

**效能目標**:
- App 啟動至可操作 < 2 秒
- 公車動態資料更新延遲 < 資料來源更新週期 (約 30-60 秒)
- 趕路建議計算 < 100ms

**限制條件**:
- 無自建後端，所有資料透過 TDX API 直接取得
- 背景更新頻率受 iOS 系統排程控制
- 需處理離線與 API 異常情境

**規模/範圍**:
- 服務地區：台北市、新北市、桃園市、桃園台北公路客運
- 預估路線數：約 500+ 條
- 預估站牌數：約 10,000+ 個

## 章程檢查

*檢查點：Phase 0 研究前必須通過。Phase 1 設計後重新檢查。*

### I. 程式碼品質 ✅
- [x] 採用 Swift 標準命名規範與 SwiftLint 檢查
- [x] 模組化設計：UI / Services / Models / Utilities 分離
- [x] 所有程式碼變更需經過 code review

### II. 測試標準 ✅
- [x] 採用 Test-First 開發流程
- [x] 核心業務邏輯（趕路建議計算、提醒觸發邏輯）達 80%+ 覆蓋率
- [x] 使用 XCTest 進行單元測試、XCUITest 進行 UI 測試

### III. 使用者體驗一致性 ✅
- [x] 遵循 Apple Human Interface Guidelines
- [x] 建立統一的設計系統（色彩、字型、間距）
- [x] 錯誤訊息以使用者可理解語言呈現
- [x] 支援 VoiceOver 與動態字體

### IV. 效能要求 ✅
- [x] App 啟動時間 < 2 秒
- [x] 互動回饋時間 < 100ms
- [x] 記憶體使用穩定，無洩漏
- [x] 使用 Instruments 進行效能監控

### 語言與文件規範 ✅
- [x] 規格文件以繁體中文撰寫
- [x] 程式碼註解使用英文
- [x] commit message 使用英文

## 專案結構

### 文件 (本功能)

```text
specs/001-bus-arrival-alert/
├── plan.md              # 本文件
├── research.md          # Phase 0 研究輸出
├── data-model.md        # Phase 1 資料模型
├── quickstart.md        # Phase 1 快速開始指南
├── contracts/           # Phase 1 API 契約
│   └── tdx-api.md       # TDX API 規格
└── tasks.md             # Phase 2 任務清單 (/speckit.tasks 產生)
```

### 原始碼 (專案根目錄)

```text
BusAlert/
├── BusAlertApp/                    # iOS App
│   ├── App/
│   │   └── BusAlertApp.swift       # App 進入點
│   ├── Models/
│   │   ├── Reminder.swift          # 提醒設定模型
│   │   ├── Route.swift             # 公車路線模型
│   │   ├── Stop.swift              # 站牌模型
│   │   └── ArrivalEstimation.swift # 到站預估模型
│   ├── Services/
│   │   ├── TDXService.swift        # TDX API 服務
│   │   ├── LocationService.swift   # 定位服務
│   │   ├── NotificationService.swift # 通知服務
│   │   ├── SpeechService.swift     # 語音播報服務
│   │   └── iCloudSyncService.swift # iCloud 同步服務
│   ├── ViewModels/
│   │   ├── ReminderListViewModel.swift
│   │   ├── CountdownViewModel.swift
│   │   └── RouteSearchViewModel.swift
│   ├── Views/
│   │   ├── ReminderListView.swift  # 提醒總覽
│   │   ├── CountdownView.swift     # 趕車倒數
│   │   ├── RouteSearchView.swift   # 路線搜尋
│   │   └── SettingsView.swift      # 設定
│   └── Utilities/
│       ├── RushAdvisor.swift       # 趕路建議計算
│       └── DistanceCalculator.swift # 距離計算
│
├── BusAlertWatch/                  # WatchOS App
│   ├── App/
│   │   └── BusAlertWatchApp.swift
│   ├── Views/
│   │   ├── WatchReminderListView.swift
│   │   └── WatchCountdownView.swift
│   └── Services/
│       └── WatchConnectivityService.swift
│
├── BusAlertKit/                    # 共享模組
│   ├── Models/                     # 共享資料模型
│   ├── Services/                   # 共享服務邏輯
│   └── Extensions/                 # 共用擴展
│
└── BusAlertTests/                  # 測試
    ├── UnitTests/
    │   ├── RushAdvisorTests.swift
    │   ├── TDXServiceTests.swift
    │   └── ReminderTests.swift
    ├── IntegrationTests/
    │   └── iCloudSyncTests.swift
    └── UITests/
        └── ReminderFlowTests.swift
```

**結構決策**: 採用 iOS + WatchOS 多平台架構，透過 BusAlertKit 共享核心模型與服務邏輯，減少重複程式碼。

## 複雜度追蹤

> 本功能符合章程原則，無需特別說明違反項目。

| 項目 | 狀態 | 說明 |
|------|------|------|
| 多平台 (iOS + WatchOS) | ✅ 合理 | 規格明確要求 Apple 生態系支援 |
| 無後端架構 | ✅ 合理 | 直接串接 TDX API + iCloud 同步，降低維運成本 |
| Background App Refresh | ⚠️ 注意 | iOS 系統限制，提醒時間可能有誤差，需於 UI 說明 |
