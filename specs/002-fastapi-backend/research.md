# 技術研究：架構重構 - FastAPI 後端服務

**功能分支**: `002-fastapi-backend`
**日期**: 2025-02-08

## 1. FastAPI + TDX API 整合

### Decision: 使用長生命週期 httpx.AsyncClient + 單例 TDX Token Manager

**Rationale**: TDX token 有效期 24 小時，使用 asyncio.Lock 保護的 singleton token manager 在 90% 有效期時主動刷新。長生命週期 httpx.AsyncClient 透過 FastAPI lifespan 管理，支援連線池重用。

**Alternatives considered**:
- Lazy refresh（遇 401 才刷新）：會造成至少一次請求失敗，thundering herd 問題。Rejected。
- Per-request token fetch：浪費 50,000/日的 TDX 額度。Rejected。
- aiohttp 替代 httpx：httpx 有更好的型別提示與 HTTP/2 支援，且為 FastAPI 生態系首選。Rejected。

**Key implementation notes**:
- 使用 `time.monotonic()` 追蹤 token 過期（避免系統時鐘調整問題）
- Double-check pattern：取得 lock 後再次檢查 token 有效性
- 遇 401 時清除 token 並重試一次
- 使用 tenacity 實作指數退避重試（最多 3 次，1s/2s/4s）
- httpx.AsyncClient 設定：connect=5s, read=10s, max_connections=100, keepalive=20

## 2. Redis 快取策略

### Decision: 兩層 TTL 策略 + Cache-aside pattern + Stampede protection

**Rationale**: TDX 靜態資料（路線、站牌）變更頻率低（spec 文件明確記載），快取 24 小時。動態資料（到站預估）TDX 更新頻率 30-60 秒，快取 30 秒可有效減少 API 呼叫同時保持資料新鮮度。

**Cache key 命名規則**:
```
tdx:routes:{city}               # 城市所有路線
tdx:routes:{city}:{keyword}     # 路線搜尋結果
tdx:stops:{city}:{route_name}   # 路線站牌
tdx:eta:{city}:{route_name}     # 到站預估
tdx:realtime:{city}:{route_name} # 即時車輛位置
```

**TTL 設定**:
| 資料類型 | TTL | 說明 |
|----------|-----|------|
| 路線資料 | 86400s (24h) | 靜態資料 |
| 站牌資料 | 86400s (24h) | 靜態資料 |
| 到站預估 | 30s | 動態資料，與 TDX 更新頻率對齊 |
| 車輛位置 | 30s | 動態資料 |

**Stampede protection**: 使用 Redis `SET NX EX` 實作分散式鎖，避免快取過期時多個請求同時呼叫 TDX API。

**Alternatives considered**:
- 記憶體內快取（cachetools）：不跨 worker 共享，重啟後遺失。Rejected（生產環境）。
- Write-through cache：需要背景排程主動刷新所有路線。增加複雜度。Rejected。
- 動態資料不快取：多個 App 同時查詢同一路線會重複呼叫 TDX。即使 30 秒快取也能大幅減少呼叫量。Rejected。

## 3. Pydantic v2 TDX Response 映射

### Decision: alias_generator=to_pascal 基底類別 + NameType 自訂 alias

**Rationale**: TDX 回應使用 PascalCase（如 RouteUID, RouteName），Pydantic v2 的 alias_generator 可自動轉換為 snake_case。NameType（Zh_tw/En 雙語名稱）需要自訂 alias 因為 Zh_tw 不符合 PascalCase 規則。

**Key implementation notes**:
- 使用 `ConfigDict(alias_generator=to_pascal, populate_by_name=True)`
- NameType 使用 `Field(alias="Zh_tw")` 處理特殊欄位名
- 內部 API response model 使用 `from_tdx()` classmethod 轉換
- 使用 `TypeAdapter(list[T])` 直接解析 JSON array

## 4. App Attest 驗證

### Decision: 使用 DCAppAttestService + 自行實作後端驗證邏輯

**Rationale**: App Attest 是 Apple 提供的裝置認證機制（iOS 14+），可密碼學證明請求來自真實裝置上的真實 App。驗證流程分為 attestation（註冊）和 assertion（每次請求）。

**App 端流程**:
1. 首次啟動：呼叫 `DCAppAttestService.shared.generateKey()` 產生金鑰對
2. 向後端取得 challenge（隨機 nonce）
3. 呼叫 `attestKey(_:clientDataHash:)` 取得 attestation object
4. 將 attestation object 傳送至後端驗證並註冊
5. 後續每次 API 呼叫：呼叫 `generateAssertion(_:clientDataHash:)` 簽署請求
6. 將 assertion 附加在 HTTP header 中傳送至後端

**後端驗證步驟（Attestation）**:
1. CBOR 解碼 attestation object
2. 驗證 X.509 憑證鏈（root → Apple App Attest CA → leaf）
3. 從 leaf certificate 提取 credCert
4. 驗證 nonce：SHA256(challenge) 必須匹配 attestation 中的 authData.extensions
5. 計算 key ID：SHA256(credCert 的 public key)
6. 儲存 key ID 與 public key 的對應關係（用於後續 assertion 驗證）
7. 初始化 counter = 0

**後端驗證步驟（Assertion）**:
1. 解析 authenticatorData（前 37 bytes）和 signature
2. 驗證 RP ID hash（前 32 bytes of authData）
3. 驗證 counter 嚴格遞增（防止重放攻擊）
4. 計算 clientDataHash = SHA256(challenge + request payload hash)
5. 驗證簽章：使用儲存的 public key 驗證 signature(authData + clientDataHash)
6. 更新 counter

**Python 依賴**:
- `cbor2`：CBOR 解碼
- `cryptography`：X.509 憑證解析、ECDSA 簽章驗證
- `pyOpenSSL`（optional）：憑證鏈驗證

**開發/測試考量**:
- **模擬器不支援 App Attest**：開發環境需要繞過機制（透過環境變數或 header flag）
- Apple 提供 sandbox 與 production 兩種環境，attestation object 內含 environment flag
- 測試時使用 mock attestation service

**Alternatives considered**:
- 使用 `pyappattest` 第三方套件：存在但維護狀態不明確，建議自行實作以確保完整控制。Considered。
- DeviceCheck API（舊版）：僅提供 2 bits per device，無法驗證個別請求。Rejected。
- 完全不做裝置驗證（API Key only）：無法防止 API 濫用。Rejected。

## 5. AWS 部署策略

### Decision: AWS ECS Fargate

**Rationale**: FastAPI 需要持久的 Redis 連線池和 TDX API HTTP 連線池，Lambda 的 per-invocation 模型會導致連線管理問題和冷啟動延遲。ECS Fargate 的 always-on 模型完美匹配此需求。

**架構**:
```
Route 53 → ALB → ECS Fargate Service (2+ tasks, multi-AZ)
                    → ElastiCache Redis (private subnet)
                    → TDX API (outbound via NAT Gateway)
```

**ECS Fargate 配置**:
| 項目 | 值 | 說明 |
|------|---|------|
| vCPU | 0.25 | I/O-bound 負載，CPU 需求低 |
| Memory | 0.5 GB | 足夠 FastAPI + httpx + redis 連線池 |
| Min tasks | 2 | 跨 AZ 高可用 |
| Max tasks | 10 | 流量高峰擴展上限 |
| Auto-scaling | CPU 60% target tracking | 60s scale-out / 300s scale-in |

**Alternatives considered**:
- Lambda + Mangum：冷啟動 2-5 秒（VPC Lambda），Redis 連線池無法跨 invocation 重用，非同步效益無法發揮。Rejected。
- ECS on EC2：需要自行管理 instance，Fargate 已足夠且免管理。Rejected。

### ElastiCache Redis 配置

| 項目 | 值 | 說明 |
|------|---|------|
| Engine | Redis 7.x | 最新穩定版 |
| Node type | cache.t4g.micro | 0.5 GB，足夠單城市快取 |
| Topology | 1 primary + 1 replica | Multi-AZ 自動 failover |
| Cluster mode | 停用 | 資料量 <500 MB，不需分片 |
| Encryption | in-transit + at-rest | 安全最佳實踐 |
| Eviction | allkeys-lru | 標準快取行為 |

### VPC 配置

```
VPC (10.0.0.0/16)
├── Public Subnets (2 AZs)
│   ├── 10.0.1.0/24 (AZ-a) ── ALB, NAT Gateway
│   └── 10.0.2.0/24 (AZ-b) ── ALB
├── Private Subnets - App (2 AZs)
│   ├── 10.0.10.0/24 (AZ-a) ── ECS Tasks
│   └── 10.0.20.0/24 (AZ-b) ── ECS Tasks
└── Private Subnets - Data (2 AZs)
    ├── 10.0.100.0/24 (AZ-a) ── ElastiCache Primary
    └── 10.0.200.0/24 (AZ-b) ── ElastiCache Replica
```

### Region 選擇

**ap-northeast-1（東京）**：距離台灣 TDX API 最近的 AWS region，最低網路延遲。

### Infrastructure as Code

**Decision: Terraform (HCL)**
- 業界標準 IaC 工具，豐富的 AWS provider 支援與社群模組
- 宣告式語法清晰描述基礎設施，`terraform plan` 提供變更預覽
- State 管理透過 S3 backend + DynamoDB locking，支援團隊協作

### CI/CD

**GitHub Actions → ECR → ECS**：使用 OIDC 認證（非長期金鑰），PR 跑測試，main 分支自動部署。

### 月度成本預估

| 項目 | 月費 (USD) |
|------|-----------|
| ECS Fargate (2 tasks) | ~$15 |
| ALB | ~$18 |
| NAT Gateway (1 AZ) | ~$32 |
| ElastiCache (2 nodes) | ~$10 |
| CloudWatch | ~$3 |
| ECR | ~$0.10 |
| **合計** | **~$79/month** |

## 6. MKDirections 最佳實踐

### Decision: Cache-with-Movement-Threshold + Haversine Fallback

**Rationale**: MKDirections 提供基於實際路網的步行距離與時間（比 Haversine 精確得多），但為網路請求，有 rate limit 和延遲。使用 50m 移動門檻 + 120s 快取過期策略平衡精確度與效能。

**快取策略**:
| 參數 | iOS | watchOS | 說明 |
|------|-----|---------|------|
| 移動門檻 | 50m | 75m | 超過才重新請求 |
| 最小請求間隔 | 30s | 60s | 硬性下限 |
| 快取最大壽命 | 120s | 120s | 超過強制重新請求 |
| 請求逾時 | 5s | 3s | 超過退回 Haversine |

**Haversine Fallback**:
| 參數 | 值 | 說明 |
|------|---|------|
| 路網修正係數 | 1.4x | 台灣都市環境直線距離修正 |
| 步行速度 | 4.5 km/h (1.25 m/s) | 保守估計，含等紅綠燈 |

**watchOS 支援**: MKDirections 在 watchOS 10+ 完整可用，但使用更保守的快取參數以節省電池。

**測試策略**: 使用 `RouteCalculating` protocol 抽象 MKDirections，測試時注入 MockRouteCalculator。

**Alternatives considered**:
- Google Directions API：需外部依賴、API key 管理、費用。Rejected。
- 完全使用 CLLocation.distance(from:)：使用 Vincenty 公式，短距離與 Haversine 差異 <0.1%。可互換使用。Considered。
- 更大的移動門檻（100m+）：趕車情境下 1 分鐘的資料延遲可能導致錯過公車。Rejected。

## 7. FastAPI Dependency Injection

### Decision: app.state singletons + Depends() chain

**Rationale**: FastAPI 原生 DI 系統足夠此用例。使用 lifespan event 初始化 singleton（TDXClient, Redis），透過 Depends() 注入至 route handler。測試時使用 `app.dependency_overrides` 替換。

**依賴層級**:
```
Route Handler
  └── BusService (Depends)
        ├── TDXClient (Depends → app.state)
        └── CacheService (Depends)
              └── Redis (Depends → app.state)
```

## 研究摘要

| 主題 | 決策 | 關鍵效益 |
|------|------|---------|
| TDX Token 管理 | Singleton + asyncio.Lock + 90% lifetime 主動刷新 | 零失敗請求 |
| HTTP Client | 長生命週期 httpx.AsyncClient via lifespan | 連線重用 |
| Redis 快取 | 24h 靜態 / 30s 動態 TTL + stampede protection | 控制 TDX 50K/日額度 |
| Pydantic | alias_generator=to_pascal + NameType 自訂 alias | 最小 boilerplate |
| 裝置認證 | App Attest (DCAppAttestService) + IDFV | 密碼學級別安全 |
| 部署 | ECS Fargate + ElastiCache + ALB | 持久連線、零冷啟動 |
| Region | ap-northeast-1（東京） | 最低 TDX 延遲 |
| IaC | Terraform (HCL) | 業界標準、變更預覽 |
| 距離計算 | MKDirections + 50m cache + Haversine fallback | 實際路網精確度 |
| watchOS | MKDirections 可用（watchOS 10+），保守快取 | 完整功能支援 |
