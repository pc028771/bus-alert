# TDX API 契約規格

**功能分支**: `001-bus-arrival-alert`
**日期**: 2025-02-07
**API 版本**: TDX API v2

## 概述

本文件定義公車進站提醒功能所需的 TDX (Transport Data eXchange) API 端點與資料格式。

**Base URL**: `https://tdx.transportdata.tw/api/basic`

## 認證

### OAuth 2.0 Client Credentials

```http
POST https://tdx.transportdata.tw/auth/realms/TDXConnect/protocol/openid-connect/token
Content-Type: application/x-www-form-urlencoded

grant_type=client_credentials&client_id={CLIENT_ID}&client_secret={CLIENT_SECRET}
```

**Response:**
```json
{
    "access_token": "eyJhbGciOiJSUzI1NiIs...",
    "expires_in": 86400,
    "token_type": "Bearer"
}
```

**Authorization Header:**
```http
Authorization: Bearer {access_token}
```

---

## API 端點

### 1. 取得公車路線資料

#### 市區公車路線

```http
GET /v2/Bus/Route/City/{City}
```

**Path Parameters:**
| 參數 | 型別 | 說明 | 範例 |
|------|------|------|------|
| City | String | 城市代碼 | Taipei, NewTaipei, Taoyuan |

**Query Parameters:**
| 參數 | 型別 | 說明 | 範例 |
|------|------|------|------|
| $select | String | 回傳欄位 | RouteUID,RouteName,DepartureStopNameZh,DestinationStopNameZh |
| $filter | String | 篩選條件 | contains(RouteName/Zh_tw,'307') |
| $top | Int | 回傳筆數上限 | 30 |
| $format | String | 回傳格式 | JSON |

**Response:**
```json
[
    {
        "RouteUID": "TPE10684",
        "RouteID": "10684",
        "HasSubRoutes": true,
        "Operators": [...],
        "AuthorityID": "TPE",
        "ProviderID": "TPE",
        "SubRoutes": [...],
        "BusRouteType": 11,
        "RouteName": {
            "Zh_tw": "307",
            "En": "307"
        },
        "DepartureStopNameZh": "撫遠街",
        "DepartureStopNameEn": "Fuyuan St.",
        "DestinationStopNameZh": "板橋",
        "DestinationStopNameEn": "Banqiao",
        "City": "Taipei",
        "CityCode": "TPE",
        "UpdateTime": "2025-02-07T00:00:00+08:00"
    }
]
```

#### 公路客運路線

```http
GET /v2/Bus/Route/InterCity
```

**Query Parameters:** 同市區公車

---

### 2. 取得站牌資料

#### 路線站牌

```http
GET /v2/Bus/StopOfRoute/City/{City}/{RouteName}
```

**Path Parameters:**
| 參數 | 型別 | 說明 | 範例 |
|------|------|------|------|
| City | String | 城市代碼 | Taipei |
| RouteName | String | 路線名稱 | 307 |

**Response:**
```json
[
    {
        "RouteUID": "TPE10684",
        "RouteID": "10684",
        "RouteName": {
            "Zh_tw": "307",
            "En": "307"
        },
        "Direction": 0,
        "Stops": [
            {
                "StopUID": "TPE15001",
                "StopID": "15001",
                "StopName": {
                    "Zh_tw": "捷運市政府站",
                    "En": "MRT City Hall Sta."
                },
                "StopBoarding": 0,
                "StopSequence": 1,
                "StopPosition": {
                    "PositionLon": 121.567904,
                    "PositionLat": 25.040857,
                    "GeoHash": "wsqqmpf"
                },
                "LocationCityCode": "TPE"
            },
            ...
        ],
        "UpdateTime": "2025-02-07T00:00:00+08:00"
    }
]
```

---

### 3. 取得即時到站預估

#### 市區公車到站預估

```http
GET /v2/Bus/EstimatedTimeOfArrival/City/{City}/{RouteName}
```

**Path Parameters:**
| 參數 | 型別 | 說明 | 範例 |
|------|------|------|------|
| City | String | 城市代碼 | Taipei |
| RouteName | String | 路線名稱 | 307 |

**Response:**
```json
[
    {
        "PlateNumb": "123-AB",
        "StopUID": "TPE15001",
        "StopID": "15001",
        "StopName": {
            "Zh_tw": "捷運市政府站",
            "En": "MRT City Hall Sta."
        },
        "RouteUID": "TPE10684",
        "RouteID": "10684",
        "RouteName": {
            "Zh_tw": "307",
            "En": "307"
        },
        "SubRouteUID": "TPE1068401",
        "SubRouteID": "1068401",
        "SubRouteName": {
            "Zh_tw": "307",
            "En": "307"
        },
        "Direction": 0,
        "EstimateTime": 180,
        "StopCountDown": -1,
        "CurrentStop": "信義光復路口",
        "DestinationStop": "板橋",
        "StopSequence": 5,
        "StopStatus": 0,
        "MessageType": 2,
        "NextBusTime": "2025-02-07T10:05:00+08:00",
        "IsLastBus": false,
        "DataTime": "2025-02-07T10:02:00+08:00",
        "TransTime": "2025-02-07T10:02:05+08:00",
        "SrcRecTime": "2025-02-07T10:02:00+08:00",
        "SrcTransTime": "2025-02-07T10:02:03+08:00",
        "SrcUpdateTime": "2025-02-07T10:02:00+08:00",
        "UpdateTime": "2025-02-07T10:02:05+08:00"
    }
]
```

**StopStatus 值對照:**
| 值 | 說明 |
|------|------|
| 0 | 正常 |
| 1 | 尚未發車 |
| 2 | 交管不停靠 |
| 3 | 末班車已過 |
| 4 | 今日未營運 |

#### 公路客運到站預估

```http
GET /v2/Bus/EstimatedTimeOfArrival/InterCity/{RouteName}
```

---

### 4. 取得即時車輛位置

```http
GET /v2/Bus/RealTimeNearStop/City/{City}/{RouteName}
```

**Response:**
```json
[
    {
        "PlateNumb": "123-AB",
        "RouteUID": "TPE10684",
        "RouteID": "10684",
        "RouteName": {
            "Zh_tw": "307",
            "En": "307"
        },
        "SubRouteUID": "TPE1068401",
        "SubRouteID": "1068401",
        "SubRouteName": {
            "Zh_tw": "307",
            "En": "307"
        },
        "Direction": 0,
        "StopUID": "TPE14998",
        "StopID": "14998",
        "StopName": {
            "Zh_tw": "信義光復路口",
            "En": "Xinyi & Guangfu Intersection"
        },
        "StopSequence": 3,
        "DutyStatus": 1,
        "BusStatus": 0,
        "A2EventType": 1,
        "GPSTime": "2025-02-07T10:01:30+08:00",
        "TransTime": "2025-02-07T10:01:35+08:00",
        "SrcRecTime": "2025-02-07T10:01:30+08:00",
        "SrcTransTime": "2025-02-07T10:01:33+08:00",
        "SrcUpdateTime": "2025-02-07T10:01:30+08:00",
        "UpdateTime": "2025-02-07T10:01:35+08:00"
    }
]
```

**A2EventType 值對照:**
| 值 | 說明 |
|------|------|
| 0 | 離站 |
| 1 | 進站 |

---

## 資料映射

### TDX → App 模型映射

| TDX 欄位 | App 模型欄位 | 說明 |
|----------|-------------|------|
| RouteUID | Route.id | 路線唯一識別碼 |
| RouteName.Zh_tw | Route.routeName | 路線名稱 |
| StopUID | Stop.id | 站牌唯一識別碼 |
| StopName.Zh_tw | Stop.stopName | 站牌名稱 |
| StopPosition.PositionLat | Stop.latitude | 緯度 |
| StopPosition.PositionLon | Stop.longitude | 經度 |
| EstimateTime | ArrivalEstimation.estimatedArrivalTime | 預估到站秒數 |
| StopStatus | ArrivalEstimation.stopStatus | 車輛狀態 |
| CurrentStop | ArrivalEstimation.currentStop | 目前所在站牌 |

---

## 錯誤處理

### HTTP 狀態碼

| 狀態碼 | 說明 | App 處理 |
|--------|------|----------|
| 200 | 成功 | 正常處理 |
| 401 | 未授權 | 重新取得 Token |
| 404 | 找不到資源 | 顯示無資料提示 |
| 429 | 請求過多 | 延遲重試 |
| 500 | 伺服器錯誤 | 顯示服務異常提示 |

### 重試策略

```swift
// 指數退避重試
let retryDelays = [1, 2, 4, 8, 16] // 秒
let maxRetries = 5
```

---

## 使用限制

| 項目 | 限制 |
|------|------|
| 每日請求上限 | 50,000 次 (免費額度) |
| 單次請求資料量 | 建議 < 1000 筆 |
| Token 有效期限 | 24 小時 |

---

## 快取策略

| 資料類型 | 快取時間 | 說明 |
|----------|----------|------|
| 路線資料 | 24 小時 | 路線異動頻率低 |
| 站牌資料 | 24 小時 | 站牌異動頻率低 |
| 到站預估 | 不快取 | 即時資料 |
| 車輛位置 | 不快取 | 即時資料 |
