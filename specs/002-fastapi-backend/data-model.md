# 資料模型：架構重構 - FastAPI 後端服務

**功能分支**: `002-fastapi-backend`
**日期**: 2025-02-08

## 實體關係圖

```
┌─────────────────────────────────────────────────────────┐
│                    後端 API (FastAPI)                     │
│                                                          │
│  ┌──────────┐    ┌──────────┐    ┌───────────────────┐  │
│  │  Route   │    │   Stop   │    │ArrivalEstimation  │  │
│  │ (路線)   │───▶│  (站牌)  │    │   (到站預估)       │  │
│  └──────────┘    └──────────┘    └───────────────────┘  │
│       │ 1:n           │                                  │
│       ▼               │                                  │
│  ┌──────────┐         │                                  │
│  │RouteStop │◀────────┘                                  │
│  │(路線站序) │                                            │
│  └──────────┘                                            │
│                                                          │
│  ┌──────────────┐    ┌──────────────┐                   │
│  │ DeviceAttest │    │  ErrorResponse│                   │
│  │ (裝置認證)    │    │  (錯誤回應)   │                   │
│  └──────────────┘    └──────────────┘                   │
└─────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────┐
│                  App 端 (iOS / watchOS)                   │
│                                                          │
│  ┌──────────┐    ┌──────────┐                           │
│  │ Reminder │    │ RushInfo │                            │
│  │(提醒設定) │    │(趕車資訊) │                            │
│  └──────────┘    └──────────┘                           │
│       │                ▲                                 │
│       │ iCloud         │ MKDirections                    │
│       ▼                │                                 │
│  ┌──────────┐    ┌──────────┐                           │
│  │NSUbiquit │    │LocationSvc│                           │
│  │ousKVStore│    │  (定位)   │                            │
│  └──────────┘    └──────────┘                           │
└─────────────────────────────────────────────────────────┘
```

---

## 後端 API Response Models

### Route (路線)

後端 API 回傳給 App 的路線資料。

| 欄位 | 型別 | 說明 | 來源 |
|------|------|------|------|
| id | String | 路線 UID (TDX RouteUID) | TDX API |
| route_number | String | 路線編號 (如 "307") | TDX RouteName.Zh_tw |
| route_name | String | 路線名稱 | TDX RouteName.Zh_tw |
| departure_stop | String | 起站名稱 | TDX DepartureStopNameZh |
| destination_stop | String | 終站名稱 | TDX DestinationStopNameZh |
| city | String | 城市代碼 | TDX City |

```python
class RouteResponse(BaseModel):
    id: str
    route_number: str
    route_name: str
    departure_stop: str
    destination_stop: str
    city: str
```

```swift
struct Route: Codable, Identifiable {
    let id: String
    let routeNumber: String
    let routeName: String
    let departureStop: String
    let destinationStop: String
    let city: String
}
```

### Stop (站牌)

| 欄位 | 型別 | 說明 | 來源 |
|------|------|------|------|
| id | String | 站牌 UID (TDX StopUID) | TDX API |
| stop_name | String | 站牌名稱 | TDX StopName.Zh_tw |
| latitude | Float | 緯度 | TDX StopPosition.PositionLat |
| longitude | Float | 經度 | TDX StopPosition.PositionLon |
| stop_sequence | Int | 站序 (1-based) | TDX StopSequence |
| direction | Int | 去返程 (0: 去程, 1: 返程) | TDX Direction |

```python
class StopResponse(BaseModel):
    id: str
    stop_name: str
    latitude: float
    longitude: float
    stop_sequence: int
    direction: int
```

```swift
struct Stop: Codable, Identifiable {
    let id: String
    let stopName: String
    let latitude: Double
    let longitude: Double
    let stopSequence: Int
    let direction: Int

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}
```

### ArrivalEstimation (到站預估)

| 欄位 | 型別 | 說明 | 來源 |
|------|------|------|------|
| route_id | String | 路線 UID | TDX RouteUID |
| stop_id | String | 站牌 UID | TDX StopUID |
| direction | Int | 去返程 | TDX Direction |
| estimated_seconds | Int? | 預估到站秒數 | TDX EstimateTime |
| stop_status | Int | 車輛狀態 (0-4) | TDX StopStatus |
| current_stop | String? | 車輛目前所在站牌 | TDX CurrentStop |
| plate_number | String? | 車牌號碼 | TDX PlateNumb |
| stop_sequence | Int? | 車輛所在站序 | TDX StopSequence |
| updated_at | String | 資料更新時間 | TDX UpdateTime |

```python
class ArrivalResponse(BaseModel):
    route_id: str
    stop_id: str
    direction: int
    estimated_seconds: int | None
    stop_status: int
    current_stop: str | None
    plate_number: str | None
    stop_sequence: int | None
    updated_at: str
```

```swift
struct ArrivalEstimation: Codable {
    let routeId: String
    let stopId: String
    let direction: Int
    let estimatedSeconds: Int?
    let stopStatus: Int
    let currentStop: String?
    let plateNumber: String?
    let stopSequence: Int?
    let updatedAt: String
}
```

**StopStatus 值對照** (與 TDX 一致):
| 值 | 說明 |
|----|------|
| 0 | 正常 |
| 1 | 尚未發車 |
| 2 | 交管不停靠 |
| 3 | 末班車已過 |
| 4 | 今日未營運 |

### ErrorResponse (統一錯誤回應)

| 欄位 | 型別 | 說明 |
|------|------|------|
| error_code | String | 錯誤代碼 (如 "TDX_UNAVAILABLE") |
| message | String | 使用者友善的錯誤訊息 (繁體中文) |
| detail | String? | 技術細節 (供 debug，僅開發環境回傳) |

```python
class ErrorResponse(BaseModel):
    error_code: str
    message: str
    detail: str | None = None
```

**錯誤代碼對照表**:
| error_code | HTTP Status | message |
|------------|------------|---------|
| INVALID_REQUEST | 400 | 請求格式不正確 |
| ATTEST_REQUIRED | 401 | 需要裝置認證 |
| ATTEST_INVALID | 403 | 裝置認證無效 |
| ROUTE_NOT_FOUND | 404 | 找不到路線資料 |
| RATE_LIMITED | 429 | 查詢過於頻繁，請稍後再試 |
| TDX_UNAVAILABLE | 502 | 交通資料來源暫時不可用 |
| SERVER_ERROR | 500 | 伺服器內部錯誤 |
| SERVICE_UNAVAILABLE | 503 | 服務暫時不可用 |

---

## App 端 Models (iCloud 儲存)

### Reminder (提醒設定)

使用者建立的進站提醒設定，儲存於 iCloud。與 001 架構相同，但移除了 TDX 相關的衍生屬性查詢（改由後端 API 提供）。

| 欄位 | 型別 | 說明 | 驗證規則 |
|------|------|------|----------|
| id | UUID | 唯一識別碼 | 系統產生 |
| routeId | String | 關聯路線 ID | 必填 |
| stopId | String | 關聯站牌 ID | 必填 |
| routeName | String? | 路線名稱 (快取) | 由後端 API 填入 |
| stopName | String? | 站牌名稱 (快取) | 由後端 API 填入 |
| advanceStops | Int | 提前站數 | 1 或 2 |
| notificationPreferences | NotificationPreferences | 提醒方式 | 至少選一種 |
| isFavorite | Bool | 是否為常用 | 預設 false |
| isActive | Bool | 是否啟用中 | 預設 false |
| createdAt | Date | 建立時間 | 系統產生 |
| updatedAt | Date | 更新時間 | 系統更新 |

```swift
struct Reminder: Codable, Identifiable {
    let id: UUID
    var routeId: String
    var stopId: String
    var routeName: String?
    var stopName: String?
    var advanceStops: Int  // 1 or 2
    var notificationPreferences: NotificationPreferences
    var isFavorite: Bool
    var isActive: Bool
    let createdAt: Date
    var updatedAt: Date
}

struct NotificationPreferences: Codable {
    var vibration: Bool
    var notification: Bool
    var speech: Bool

    var isValid: Bool { vibration || notification || speech }
}
```

### RushInfo (趕車資訊)

App 本機計算結果，不儲存。

| 欄位 | 型別 | 說明 | 來源 |
|------|------|------|------|
| distance | Double | 步行距離 (公尺) | MKDirections 或 Haversine |
| travelTime | Double | 預估步行時間 (秒) | MKDirections 或估算 |
| advice | RushAdvice | 趕路建議等級 | App 計算 |
| source | EstimateSource | 資料來源標記 | .mapKit 或 .haversine |

```swift
struct RushInfo {
    let distance: Double       // meters
    let travelTime: Double     // seconds
    let advice: RushAdvice
    let source: EstimateSource
}

enum RushAdvice {
    case relaxed    // 步行時間 < 到站時間 * 0.5
    case normal     // 步行時間 < 到站時間 * 0.8
    case hurry      // 步行時間 < 到站時間
    case run        // 步行時間 < 到站時間 * 1.3
    case unlikely   // 步行時間 >= 到站時間 * 1.3
}

enum EstimateSource {
    case mapKit     // MKDirections 實際路網
    case haversine  // Haversine 直線距離估算
}
```

---

## 後端 Internal Models (TDX Response)

TDX API 回應的內部 Pydantic 模型，不直接暴露給 App。

```python
class TDXBaseModel(BaseModel):
    model_config = ConfigDict(
        alias_generator=to_pascal,
        populate_by_name=True,
    )

class NameType(BaseModel):
    zh_tw: str = Field(default="", alias="Zh_tw")
    en: str = Field(default="", alias="En")
    model_config = ConfigDict(populate_by_name=True)

class TDXRoute(TDXBaseModel):
    route_uid: str
    route_id: str
    route_name: NameType
    departure_stop_name_zh: str = ""
    destination_stop_name_zh: str = ""
    city: str = ""

class StopPosition(TDXBaseModel):
    position_lon: float
    position_lat: float

class TDXStop(TDXBaseModel):
    stop_uid: str
    stop_id: str
    stop_name: NameType
    stop_sequence: int
    stop_position: StopPosition

class TDXStopOfRoute(TDXBaseModel):
    route_uid: str
    direction: int
    stops: list[TDXStop]

class TDXEstimatedArrival(TDXBaseModel):
    stop_uid: str
    stop_id: str
    route_uid: str
    direction: int
    estimate_time: int | None = None
    stop_status: int = 0
    current_stop: str | None = None
    plate_numb: str | None = None
    stop_sequence: int | None = None
    update_time: str = ""
```

---

## 資料流

```
┌──────────────────────────────────────────────────────┐
│                      TDX API                          │
│  Route, StopOfRoute, EstimatedTimeOfArrival,          │
│  RealTimeNearStop                                     │
└──────────────────────────┬───────────────────────────┘
                           │ OAuth 2.0 Bearer Token
                           ▼
┌──────────────────────────────────────────────────────┐
│              FastAPI 後端服務                          │
│  ┌──────────────┐  ┌──────────────┐                  │
│  │ TDX Client   │  │ Redis Cache  │                  │
│  │ (httpx async) │  │ (ElastiCache)│                  │
│  └──────┬───────┘  └──────┬───────┘                  │
│         │                  │                          │
│         ▼                  ▼                          │
│  ┌──────────────────────────────────┐                │
│  │ Routers (routes, stops, arrivals)│                │
│  │ + App Attest Middleware          │                │
│  │ + Rate Limiting Middleware       │                │
│  └──────────────┬───────────────────┘                │
└─────────────────┼────────────────────────────────────┘
                  │ REST API (/api/v1/...)
                  ▼
┌──────────────────────────────────────────────────────┐
│                  App 端                               │
│  ┌──────────────┐  ┌──────────────┐                  │
│  │BackendAPI    │  │ MKDirections │                  │
│  │Service       │  │ (步行路線)    │                  │
│  └──────┬───────┘  └──────┬───────┘                  │
│         │                  │                          │
│         ▼                  ▼                          │
│  ┌──────────────────────────────────┐                │
│  │ ViewModels → Views               │                │
│  └──────────────────────────────────┘                │
│         │                                            │
│         ▼                                            │
│  ┌──────────────┐  ┌──────────────┐                  │
│  │ iCloud Sync  │  │ 本機通知/語音 │                  │
│  │ (Reminder)   │  │ (Notification)│                  │
│  └──────────────┘  └──────────────┘                  │
└──────────────────────────────────────────────────────┘
```

---

## 唯一性規則

| 實體 | 唯一鍵 | 儲存位置 |
|------|--------|---------|
| Route | id (RouteUID) | 後端 Redis 快取 |
| Stop | id (StopUID) + direction | 後端 Redis 快取 |
| ArrivalEstimation | route_id + stop_id + direction | 後端 Redis 快取 (30s TTL) |
| Reminder | id (UUID) | App iCloud |
| DeviceAttest | device_id (IDFV) | 後端記憶體/Redis |

## 驗證規則

1. **Reminder.advanceStops** MUST 為 1 或 2
2. **Reminder.notificationPreferences** 至少選擇一種提醒方式
3. **Route.city** MUST 為 Taipei, NewTaipei, Taoyuan, InterCity 其一
4. **Stop.direction** MUST 為 0（去程）或 1（返程）
5. **ArrivalEstimation.stop_status** MUST 為 0-4 之間的整數
