# Backend API 契約規格

**功能分支**: `002-fastapi-backend`
**日期**: 2025-02-08
**API 版本**: v1
**Base URL**: `https://{host}/api/v1`

## 認證

所有 API 端點（除健康檢查外）MUST 包含 App Attest assertion header。

### Headers

| Header | 說明 | 必填 |
|--------|------|------|
| X-Device-ID | identifierForVendor (UUID) | Yes |
| X-Attest-Assertion | Base64-encoded App Attest assertion | Yes |
| X-Attest-Challenge | 用於簽署的 challenge nonce | Yes |

### 裝置註冊 (Attestation)

```http
POST /api/v1/attest/register
Content-Type: application/json

{
    "device_id": "550e8400-e29b-41d4-a716-446655440000",
    "attestation_object": "<base64-encoded attestation>",
    "challenge": "<server-generated challenge>"
}
```

**Response (200)**:
```json
{
    "registered": true,
    "device_id": "550e8400-e29b-41d4-a716-446655440000"
}
```

### Challenge 取得

```http
GET /api/v1/attest/challenge?device_id={device_id}
```

**Response (200)**:
```json
{
    "challenge": "<random nonce>"
}
```

---

## API 端點

### 1. 路線搜尋

```http
GET /api/v1/routes/{city}?keyword={keyword}
```

**Path Parameters:**
| 參數 | 型別 | 說明 | 範例 |
|------|------|------|------|
| city | String | 城市代碼 | Taipei, NewTaipei, Taoyuan, InterCity |

**Query Parameters:**
| 參數 | 型別 | 必填 | 說明 | 範例 |
|------|------|------|------|------|
| keyword | String | No | 路線名稱關鍵字 | 307 |

**Response (200)**:
```json
[
    {
        "id": "TPE10684",
        "route_number": "307",
        "route_name": "307",
        "departure_stop": "撫遠街",
        "destination_stop": "板橋",
        "city": "Taipei"
    }
]
```

**Error Responses:**
- 400: `INVALID_REQUEST` — 城市代碼無效
- 502: `TDX_UNAVAILABLE` — TDX API 不可用

---

### 2. 路線站牌查詢

```http
GET /api/v1/routes/{city}/{route_name}/stops
```

**Path Parameters:**
| 參數 | 型別 | 說明 | 範例 |
|------|------|------|------|
| city | String | 城市代碼 | Taipei |
| route_name | String | 路線名稱 | 307 |

**Response (200)**:
```json
[
    {
        "direction": 0,
        "direction_name": "去程",
        "stops": [
            {
                "id": "TPE15001",
                "stop_name": "捷運市政府站",
                "latitude": 25.040857,
                "longitude": 121.567904,
                "stop_sequence": 1,
                "direction": 0
            }
        ]
    },
    {
        "direction": 1,
        "direction_name": "返程",
        "stops": [...]
    }
]
```

**Wrapper Model:**
```python
class StopOfRouteResponse(BaseModel):
    direction: int
    direction_name: str
    stops: list[StopResponse]
```

**Error Responses:**
- 404: `ROUTE_NOT_FOUND` — 找不到路線
- 502: `TDX_UNAVAILABLE` — TDX API 不可用

---

### 3. 即時到站預估

```http
GET /api/v1/arrivals/{city}/{route_name}?stop_id={stop_id}&direction={direction}
```

**Path Parameters:**
| 參數 | 型別 | 說明 | 範例 |
|------|------|------|------|
| city | String | 城市代碼 | Taipei |
| route_name | String | 路線名稱 | 307 |

**Query Parameters:**
| 參數 | 型別 | 必填 | 說明 | 範例 |
|------|------|------|------|------|
| stop_id | String | No | 篩選特定站牌 | TPE15001 |
| direction | Int | No | 篩選去返程 (0/1) | 0 |

**Response (200)**:
```json
[
    {
        "route_id": "TPE10684",
        "stop_id": "TPE15001",
        "direction": 0,
        "estimated_seconds": 180,
        "stop_status": 0,
        "current_stop": "信義光復路口",
        "plate_number": "123-AB",
        "stop_sequence": 5,
        "updated_at": "2025-02-08T10:02:05+08:00"
    }
]
```

**Error Responses:**
- 404: `ROUTE_NOT_FOUND` — 找不到路線
- 502: `TDX_UNAVAILABLE` — TDX API 不可用

---

### 4. 健康檢查

```http
GET /api/v1/health
```

**無需認證。**

**Response (200)**:
```json
{
    "status": "healthy",
    "redis": "connected",
    "tdx": "reachable",
    "version": "1.0.0",
    "timestamp": "2025-02-08T10:00:00+08:00"
}
```

**Response (503)** — 服務降級:
```json
{
    "status": "degraded",
    "redis": "connected",
    "tdx": "unreachable",
    "version": "1.0.0",
    "timestamp": "2025-02-08T10:00:00+08:00"
}
```

---

## 統一錯誤回應格式

所有非 2xx 回應 MUST 使用此格式：

```json
{
    "error_code": "TDX_UNAVAILABLE",
    "message": "交通資料來源暫時不可用",
    "detail": "TDX API returned 503"  // 僅開發環境
}
```

| HTTP Status | error_code | message |
|-------------|-----------|---------|
| 400 | INVALID_REQUEST | 請求格式不正確 |
| 401 | ATTEST_REQUIRED | 需要裝置認證 |
| 403 | ATTEST_INVALID | 裝置認證無效 |
| 404 | ROUTE_NOT_FOUND | 找不到路線資料 |
| 429 | RATE_LIMITED | 查詢過於頻繁，請稍後再試 |
| 500 | SERVER_ERROR | 伺服器內部錯誤 |
| 502 | TDX_UNAVAILABLE | 交通資料來源暫時不可用 |
| 503 | SERVICE_UNAVAILABLE | 服務暫時不可用 |

---

## Rate Limiting

Per-device rate limiting 基於 X-Device-ID header：

| 端點類型 | 限制 | 視窗 |
|---------|------|------|
| 路線搜尋 | 30 req | 1 分鐘 |
| 站牌查詢 | 30 req | 1 分鐘 |
| 到站預估 | 60 req | 1 分鐘 |
| 整體 | 120 req | 1 分鐘 |

超過限制時回傳 429 + `Retry-After` header。

---

## 快取行為

| 端點 | Redis TTL | Cache-Control Header |
|------|-----------|---------------------|
| /routes/{city} | 86400s | max-age=3600 |
| /routes/{city}/{route}/stops | 86400s | max-age=3600 |
| /arrivals/{city}/{route} | 30s | max-age=15, must-revalidate |
| /health | 不快取 | no-cache |

App 端應根據 Cache-Control header 管理本機靜態資料快取。

---

## TDX → Backend API 映射

| TDX 端點 | Backend 端點 | TDX Path |
|---------|-------------|----------|
| 市區公車路線 | GET /routes/{city} | /v2/Bus/Route/City/{City} |
| 公路客運路線 | GET /routes/InterCity | /v2/Bus/Route/InterCity |
| 路線站牌 | GET /routes/{city}/{route}/stops | /v2/Bus/StopOfRoute/City/{City}/{Route} |
| 到站預估 | GET /arrivals/{city}/{route} | /v2/Bus/EstimatedTimeOfArrival/City/{City}/{Route} |

---

## Pagination

路線搜尋端點支援分頁：

| 參數 | 型別 | 預設 | 上限 | 說明 |
|------|------|------|------|------|
| limit | Int | 30 | 100 | 每頁筆數 |
| offset | Int | 0 | - | 起始位置 |

**Response Header:**
```
X-Total-Count: 150
```
