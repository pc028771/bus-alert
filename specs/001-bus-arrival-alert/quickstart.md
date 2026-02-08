# 快速開始指南：公車進站提醒

**功能分支**: `001-bus-arrival-alert`
**日期**: 2025-02-07

## 環境需求

### 開發環境

| 項目 | 版本 | 說明 |
|------|------|------|
| macOS | 14.0+ | Sonoma 或更新 |
| Xcode | 15.0+ | 含 iOS 17 / watchOS 10 SDK |
| Swift | 5.9+ | 隨 Xcode 安裝 |

### 目標平台

| 平台 | 最低版本 |
|------|----------|
| iOS | 17.0 |
| watchOS | 10.0 |

### 外部服務

| 服務 | 用途 | 申請連結 |
|------|------|----------|
| TDX API | 公車動態資料 | https://tdx.transportdata.tw/ |
| Apple Developer | App 發布、iCloud | https://developer.apple.com/ |

---

## 專案設定

### 1. 建立 Xcode 專案

```bash
# 使用 Xcode 建立新專案
# 選擇: App (Multiplatform)
# Product Name: BusAlert
# Organization Identifier: com.yourname
# 勾選: Include Tests
```

### 2. 專案結構

```
BusAlert.xcodeproj
├── BusAlertApp/          # iOS App Target
├── BusAlertWatch/        # WatchOS App Target
├── BusAlertKit/          # Shared Framework Target
└── BusAlertTests/        # Test Target
```

### 3. 加入 Capability

在 Xcode 專案設定中加入以下 Capabilities:

**iOS App:**
- Background Modes
  - [x] Background fetch
  - [x] Background processing
- Push Notifications (本機通知需要)
- iCloud
  - [x] Key-value storage

**WatchOS App:**
- Background Modes
  - [x] Background fetch

---

## 環境設定

### 1. TDX API 設定

1. 前往 [TDX 平台](https://tdx.transportdata.tw/) 註冊帳號
2. 建立應用程式，取得 Client ID 與 Client Secret
3. 建立設定檔 `Config.xcconfig`:

```
// Config.xcconfig
TDX_CLIENT_ID = your_client_id
TDX_CLIENT_SECRET = your_client_secret
```

4. 在 Info.plist 中引用:

```xml
<key>TDXClientID</key>
<string>$(TDX_CLIENT_ID)</string>
<key>TDXClientSecret</key>
<string>$(TDX_CLIENT_SECRET)</string>
```

### 2. iCloud 設定

1. 在 Apple Developer Portal 啟用 iCloud 服務
2. 確認 App ID 已勾選 iCloud (Key-value storage)
3. 在 Entitlements 檔案中設定:

```xml
<key>com.apple.developer.ubiquity-kvstore-identifier</key>
<string>$(TeamIdentifierPrefix)$(CFBundleIdentifier)</string>
```

### 3. Background Tasks 設定

在 Info.plist 中加入:

```xml
<key>BGTaskSchedulerPermittedIdentifiers</key>
<array>
    <string>com.busalert.refresh</string>
</array>
```

---

## 開發流程

### 1. 建立共享模組 (BusAlertKit)

```swift
// BusAlertKit/Models/Reminder.swift
import Foundation

public struct Reminder: Codable, Identifiable {
    public let id: UUID
    public var routeId: String
    public var stopId: String
    public var advanceStops: Int
    public var notificationPreferences: NotificationPreferences
    public var isFavorite: Bool
    public var isActive: Bool
    public let createdAt: Date
    public var updatedAt: Date

    public init(routeId: String, stopId: String, advanceStops: Int = 2) {
        self.id = UUID()
        self.routeId = routeId
        self.stopId = stopId
        self.advanceStops = advanceStops
        self.notificationPreferences = NotificationPreferences()
        self.isFavorite = false
        self.isActive = false
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}
```

### 2. 實作 TDX 服務

```swift
// BusAlertApp/Services/TDXService.swift
import Foundation

class TDXService {
    private var accessToken: String?
    private var tokenExpiry: Date?

    func fetchEstimatedArrivals(route: String, city: String) async throws -> [ArrivalEstimation] {
        let token = try await getValidToken()
        let url = URL(string: "https://tdx.transportdata.tw/api/basic/v2/Bus/EstimatedTimeOfArrival/City/\(city)/\(route)")!

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode([ArrivalEstimation].self, from: data)
    }

    private func getValidToken() async throws -> String {
        if let token = accessToken, let expiry = tokenExpiry, expiry > Date() {
            return token
        }
        return try await refreshToken()
    }

    private func refreshToken() async throws -> String {
        // OAuth 2.0 token 取得邏輯
        // ...
    }
}
```

### 3. 實作通知服務

```swift
// BusAlertApp/Services/NotificationService.swift
import UserNotifications

class NotificationService {
    func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()

        if settings.authorizationStatus == .notDetermined {
            return try await center.requestAuthorization(options: [.alert, .sound, .badge])
        }
        return settings.authorizationStatus == .authorized
    }

    func scheduleArrivalNotification(reminder: Reminder, arrival: ArrivalEstimation) {
        let content = UNMutableNotificationContent()
        content.title = "公車即將到站"
        content.body = "\(arrival.routeName) 公車即將抵達 \(arrival.stopName)"
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: TimeInterval(arrival.estimatedArrivalTime ?? 60),
            repeats: false
        )

        let request = UNNotificationRequest(
            identifier: reminder.id.uuidString,
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request)
    }
}
```

---

## 測試

### 1. 執行單元測試

```bash
# 在 Xcode 中
# Product > Test (⌘U)

# 或使用 xcodebuild
xcodebuild test -scheme BusAlert -destination 'platform=iOS Simulator,name=iPhone 15'
```

### 2. 測試範例

```swift
// BusAlertTests/UnitTests/RushAdvisorTests.swift
import XCTest
@testable import BusAlertKit

final class RushAdvisorTests: XCTestCase {

    func testRelaxedAdvice() {
        // 距離 100 公尺，公車 5 分鐘後到
        let advice = RushAdvisor.calculate(
            distanceToStop: 100,
            busArrivalTime: 300
        )
        XCTAssertEqual(advice, .relaxed)
    }

    func testRunAdvice() {
        // 距離 300 公尺，公車 2 分鐘後到
        let advice = RushAdvisor.calculate(
            distanceToStop: 300,
            busArrivalTime: 120
        )
        XCTAssertEqual(advice, .run)
    }

    func testUnlikelyAdvice() {
        // 距離 500 公尺，公車 1 分鐘後到
        let advice = RushAdvisor.calculate(
            distanceToStop: 500,
            busArrivalTime: 60
        )
        XCTAssertEqual(advice, .unlikely)
    }
}
```

---

## 常見問題

### Q: TDX API 回傳 401 錯誤？

A: Token 可能已過期，確認 Token 重新取得邏輯正確。

### Q: 背景更新沒有執行？

A: 確認以下項目:
1. Background Modes Capability 已啟用
2. BGTaskSchedulerPermittedIdentifiers 已設定
3. 使用模擬器時，可用 Debug 選單手動觸發背景任務

### Q: iCloud 同步不生效？

A: 確認以下項目:
1. 裝置已登入 iCloud
2. App 的 iCloud 儲存空間未滿
3. Entitlements 設定正確

---

## 下一步

1. 執行 `/speckit.tasks` 產生任務清單
2. 依照任務清單實作功能
3. 完成後執行 `/speckit.analyze` 進行品質檢查
