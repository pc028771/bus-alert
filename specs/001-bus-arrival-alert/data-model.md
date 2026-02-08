# 資料模型：公車進站提醒

**功能分支**: `001-bus-arrival-alert`
**日期**: 2025-02-07

## 實體關係圖

```
┌─────────────────┐       ┌─────────────────┐
│    Reminder     │──────▶│     Route       │
│  (提醒設定)      │   n:1 │   (公車路線)     │
└────────┬────────┘       └─────────────────┘
         │                         │
         │ n:1                     │ 1:n
         ▼                         ▼
┌─────────────────┐       ┌─────────────────┐
│      Stop       │◀──────│   RouteStop     │
│    (站牌)        │   n:1 │  (路線站序)      │
└─────────────────┘       └─────────────────┘
                                   │
                                   │ 1:n
                                   ▼
                          ┌─────────────────┐
                          │ArrivalEstimation│
                          │  (到站預估)      │
                          └─────────────────┘
```

---

## 實體定義

### Reminder (提醒設定)

使用者建立的進站提醒設定，為核心業務實體。

| 欄位 | 型別 | 說明 | 驗證規則 |
|------|------|------|----------|
| id | UUID | 唯一識別碼 | 系統產生 |
| routeId | String | 關聯路線 ID | 必填，需存在於路線資料 |
| stopId | String | 關聯站牌 ID | 必填，需存在於該路線 |
| advanceStops | Int | 提前站數 | 1 或 2 |
| notificationPreferences | NotificationPreferences | 提醒方式偏好 | 至少選擇一種 |
| isFavorite | Bool | 是否為常用設定 | 預設 false |
| isActive | Bool | 是否啟用中 | 預設 false |
| createdAt | Date | 建立時間 | 系統產生 |
| updatedAt | Date | 更新時間 | 系統更新 |

```swift
struct Reminder: Codable, Identifiable {
    let id: UUID
    var routeId: String
    var stopId: String
    var advanceStops: Int // 1 or 2
    var notificationPreferences: NotificationPreferences
    var isFavorite: Bool
    var isActive: Bool
    let createdAt: Date
    var updatedAt: Date

    // 衍生屬性
    var routeName: String? // 從 Route 取得
    var stopName: String?  // 從 Stop 取得
}

struct NotificationPreferences: Codable {
    var vibration: Bool
    var notification: Bool
    var speech: Bool

    var isValid: Bool {
        vibration || notification || speech
    }
}
```

### Route (公車路線)

公車路線資料，來自 TDX API。

| 欄位 | 型別 | 說明 | 來源 |
|------|------|------|------|
| id | String | 路線 ID (TDX RouteUID) | TDX API |
| routeNumber | String | 路線編號 (如 "307") | TDX API |
| routeName | String | 路線名稱 | TDX API |
| departureStop | String | 起站名稱 | TDX API |
| destinationStop | String | 終站名稱 | TDX API |
| city | City | 所屬城市 | TDX API |
| routeType | RouteType | 路線類型 | TDX API |

```swift
struct Route: Codable, Identifiable {
    let id: String           // RouteUID
    let routeNumber: String  // "307"
    let routeName: String    // "307路"
    let departureStop: String
    let destinationStop: String
    let city: City
    let routeType: RouteType
}

enum City: String, Codable {
    case taipei = "Taipei"
    case newTaipei = "NewTaipei"
    case taoyuan = "Taoyuan"
    case interCity = "InterCity"
}

enum RouteType: String, Codable {
    case cityBus = "CityBus"
    case interCityBus = "InterCityBus"
}
```

### Stop (站牌)

公車站牌資料，來自 TDX API。

| 欄位 | 型別 | 說明 | 來源 |
|------|------|------|------|
| id | String | 站牌 ID (TDX StopUID) | TDX API |
| stopName | String | 站牌名稱 | TDX API |
| stopCode | String? | 站牌編號 | TDX API |
| latitude | Double | 緯度 | TDX API |
| longitude | Double | 經度 | TDX API |
| city | City | 所屬城市 | TDX API |

```swift
struct Stop: Codable, Identifiable {
    let id: String          // StopUID
    let stopName: String    // "捷運市政府站"
    let stopCode: String?   // 站牌編號
    let latitude: Double
    let longitude: Double
    let city: City

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}
```

### RouteStop (路線站序)

路線與站牌的關聯，包含站序資訊。

| 欄位 | 型別 | 說明 | 來源 |
|------|------|------|------|
| routeId | String | 路線 ID | TDX API |
| stopId | String | 站牌 ID | TDX API |
| direction | Int | 去返程 (0: 去程, 1: 返程) | TDX API |
| stopSequence | Int | 站序 (1-based) | TDX API |

```swift
struct RouteStop: Codable {
    let routeId: String
    let stopId: String
    let direction: Int      // 0: 去程, 1: 返程
    let stopSequence: Int   // 站序
}
```

### ArrivalEstimation (到站預估)

公車即時到站預估資料，來自 TDX API 即時更新。

| 欄位 | 型別 | 說明 | 來源 |
|------|------|------|------|
| routeId | String | 路線 ID | TDX API |
| stopId | String | 站牌 ID | TDX API |
| direction | Int | 去返程 | TDX API |
| estimatedArrivalTime | Int? | 預估到站秒數 | TDX API |
| stopStatus | StopStatus | 車輛狀態 | TDX API |
| currentStop | String? | 車輛目前所在站牌 | TDX API |
| plateNumber | String? | 車牌號碼 | TDX API |
| updatedAt | Date | 資料更新時間 | TDX API |

```swift
struct ArrivalEstimation: Codable {
    let routeId: String
    let stopId: String
    let direction: Int
    let estimatedArrivalTime: Int? // 秒，nil 表示無資料
    let stopStatus: StopStatus
    let currentStop: String?
    let plateNumber: String?
    let updatedAt: Date

    var estimatedArrivalDate: Date? {
        guard let seconds = estimatedArrivalTime else { return nil }
        return Date().addingTimeInterval(TimeInterval(seconds))
    }

    var stopsAway: Int? // 距離目標站還有幾站
}

enum StopStatus: Int, Codable {
    case normal = 0         // 正常
    case notDeparted = 1    // 尚未發車
    case notOperate = 2     // 交管不停靠
    case endService = 3     // 末班車已過
    case notRunning = 4     // 今日未營運
}
```

---

## 狀態轉換

### Reminder 狀態

```
┌─────────┐    啟用     ┌─────────┐    觸發提醒   ┌─────────┐
│ 未啟用   │──────────▶│  監控中  │─────────────▶│ 已通知   │
│(inactive)│           │ (active) │              │(notified)│
└─────────┘           └─────────┘              └─────────┘
     ▲                      │                       │
     │                      │ 停用                  │ 重新啟用
     │                      ▼                       │
     └──────────────────────┴───────────────────────┘
```

### ArrivalEstimation 狀態

```
┌─────────────┐
│ 尚未發車     │ stopStatus = 1
└──────┬──────┘
       │ 發車
       ▼
┌─────────────┐
│ 行駛中       │ stopStatus = 0, estimatedArrivalTime > 0
└──────┬──────┘
       │ 進站
       ▼
┌─────────────┐
│ 即將到站     │ estimatedArrivalTime <= 提醒門檻
└──────┬──────┘
       │ 到站
       ▼
┌─────────────┐
│ 已到站/離站  │ 下一班次資料
└─────────────┘
```

---

## 資料關係

### 驗證規則

1. **Reminder.routeId** 必須對應有效的 Route.id
2. **Reminder.stopId** 必須存在於該 Route 的 RouteStop 中
3. **Reminder.advanceStops** 必須為 1 或 2
4. **Reminder.notificationPreferences** 至少需選擇一種提醒方式
5. 同一 Route + Stop 組合可建立多組 Reminder（不同提前站數）

### 唯一性規則

| 實體 | 唯一鍵 |
|------|--------|
| Reminder | id (UUID) |
| Route | id (RouteUID from TDX) |
| Stop | id (StopUID from TDX) |
| RouteStop | routeId + stopId + direction |
| ArrivalEstimation | routeId + stopId + direction + plateNumber |

---

## 本機儲存結構

### iCloud 同步 (NSUbiquitousKeyValueStore)

```swift
// Key: "reminders"
// Value: JSON encoded [Reminder]
[
    {
        "id": "550e8400-e29b-41d4-a716-446655440000",
        "routeId": "TPE307",
        "stopId": "TPE15001",
        "advanceStops": 2,
        "notificationPreferences": {
            "vibration": true,
            "notification": true,
            "speech": false
        },
        "isFavorite": true,
        "isActive": false,
        "createdAt": "2025-02-07T10:00:00Z",
        "updatedAt": "2025-02-07T10:00:00Z"
    }
]
```

### 本機快取 (UserDefaults / FileManager)

```swift
// 路線與站牌資料快取
// Key: "routeCache_{city}"
// Key: "stopCache_{city}"
// Key: "routeStopCache_{routeId}"

// 快取過期時間: 24 小時
// 資料更新策略: App 啟動時背景更新
```

---

## 資料流

```
┌─────────────────────────────────────────────────────────────┐
│                         TDX API                             │
│  (路線、站牌、到站預估)                                        │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                      TDXService                             │
│  - 快取管理                                                   │
│  - API 呼叫與解析                                             │
│  - Token 管理                                                │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                      本機資料層                              │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐       │
│  │  UserDefaults │  │ FileManager  │  │   iCloud     │       │
│  │  (偏好設定)    │  │  (快取資料)   │  │ (提醒設定)   │       │
│  └──────────────┘  └──────────────┘  └──────────────┘       │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                     ViewModels                              │
│  - ReminderListViewModel                                    │
│  - CountdownViewModel                                       │
│  - RouteSearchViewModel                                     │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                        Views                                │
│  - iOS App Views                                            │
│  - WatchOS App Views                                        │
└─────────────────────────────────────────────────────────────┘
```
