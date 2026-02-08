# Implementation Plan: 架構重構 - FastAPI 後端服務

**Branch**: `002-fastapi-backend` | **Date**: 2025-02-08 | **Spec**: [spec.md](spec.md)
**Input**: Feature specification from `/specs/002-fastapi-backend/spec.md`

## Summary

將公車進站提醒 App 從純 App 架構重構為 App + Python FastAPI 後端服務架構。App 端簡化為顯示、iCloud 儲存、MKDirections 距離計算與本機通知。TDX API 整合、資料快取、認證管理全部移至 FastAPI 後端服務，部署於 AWS（ECS 或 Lambda）搭配 ElastiCache（Redis）。App 透過 App Attest + identifierForVendor 進行裝置認證，後端提供 URL path versioning（`/api/v1/...`）REST API。

## Technical Context

**Language/Version**: Python 3.11+（後端）、Swift 5.9+（App 端）
**Primary Dependencies**:
- 後端：FastAPI, uvicorn, httpx (TDX API 呼叫), redis (快取), pydantic (資料驗證), structlog (structured logging)
- App 端：SwiftUI, MapKit (MKDirections), BusAlertKit (共享模組), DeviceCheck (App Attest)
**Storage**: AWS ElastiCache (Redis) 快取 TDX 資料；App 端 iCloud (NSUbiquitousKeyValueStore) 儲存提醒設定
**Testing**:
- 後端：pytest, pytest-asyncio, httpx (test client), fakeredis
- App 端：XCTest (沿用 001 架構既有測試)
**Target Platform**: AWS ECS/Lambda (後端)、iOS 17.0+ / watchOS 10.0+ (App 端)
**Project Type**: Mobile + API
**Performance Goals**: API p95 < 500ms、快取命中 < 50ms、服務可用率 99.5%
**Constraints**: App 端不得包含 TDX API 金鑰、不得直接呼叫 TDX API；後端不儲存使用者個人資料
**Scale/Scope**: 3 城市公車路線 + 公路客運、單一後端服務、iOS + watchOS 雙平台

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

### Pre-Phase 0 Gate

| 原則 | 狀態 | 說明 |
|------|------|------|
| I. 程式碼品質 | PASS | 後端採用 Python linting (ruff/black)、App 端沿用 SwiftLint。單一職責：後端僅處理 TDX 代理與快取、App 僅顯示與本機計算。DRY：共用 Pydantic models 定義 API schema。 |
| II. 測試標準 | PASS | Test-First：後端 pytest 先寫測試、App 端 XCTest 先寫測試。測試分層：單元測試（邏輯）+ 整合測試（Redis/TDX）+ 契約測試（OpenAPI schema validation）。 |
| III. 使用者體驗一致性 | PASS | 沿用 001 的 DesignSystem。錯誤處理：後端統一錯誤格式 FR-018，App 端友善錯誤訊息 FR-009。無障礙：沿用 VoiceOver 支援。 |
| IV. 效能要求 | PASS | API p95 < 500ms（spec SC-002）、快取命中 < 50ms（SC-006）。CloudWatch 監控 FR-019a/FR-019b。效能基準測試納入 CI。 |
| 語言與文件規範 | PASS | 規格文件以繁體中文撰寫。程式碼註解英文。commit message 英文。 |
| 開發工作流程 | PASS | 遵循 specify → clarify → plan → tasks → analyze → implement 流程。 |

**Gate Result**: PASS — 無違規項目，可進入 Phase 0。

## Project Structure

### Documentation (this feature)

```text
specs/002-fastapi-backend/
├── plan.md              # This file
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/           # Phase 1 output (OpenAPI spec)
│   └── backend-api.md   # REST API contract
└── tasks.md             # Phase 2 output (/speckit.tasks)
```

### Source Code (repository root)

```text
backend/
├── app/
│   ├── main.py              # FastAPI app entry point
│   ├── config.py            # Settings (env vars, TDX credentials)
│   ├── dependencies.py      # Dependency injection (Redis, TDX client)
│   ├── models/
│   │   ├── route.py         # Route Pydantic models
│   │   ├── stop.py          # Stop Pydantic models
│   │   ├── arrival.py       # ArrivalEstimation models
│   │   └── error.py         # Unified error response model
│   ├── routers/
│   │   ├── routes.py        # /api/v1/routes endpoints
│   │   ├── stops.py         # /api/v1/stops endpoints
│   │   ├── arrivals.py      # /api/v1/arrivals endpoints
│   │   └── health.py        # /api/v1/health endpoint
│   ├── services/
│   │   ├── tdx_auth.py      # TDX OAuth 2.0 token management
│   │   ├── tdx_client.py    # TDX API integration
│   │   └── cache.py         # Redis cache service
│   └── middleware/
│       ├── attest.py        # App Attest verification middleware
│       └── rate_limit.py    # Per-device rate limiting
├── tests/
│   ├── unit/
│   │   ├── test_tdx_client.py
│   │   ├── test_cache.py
│   │   └── test_models.py
│   ├── integration/
│   │   ├── test_routes_api.py
│   │   ├── test_stops_api.py
│   │   └── test_arrivals_api.py
│   └── contract/
│       └── test_openapi_schema.py
├── Dockerfile
├── requirements.txt
├── pyproject.toml
└── README.md

infra/                       # Terraform infrastructure (NEW)
├── main.tf                  # Provider config, S3 backend
├── variables.tf             # Input variables
├── outputs.tf               # Output values (ALB URL, ECR URI, etc.)
├── vpc.tf                   # VPC, subnets, NAT Gateway
├── ecs.tf                   # ECS cluster, service, task definition, ALB
├── elasticache.tf           # Redis ElastiCache
├── ecr.tf                   # ECR repository
├── cloudwatch.tf            # CloudWatch logs, metrics, alarms
├── iam.tf                   # IAM roles, policies
├── security_groups.tf       # Security groups
└── terraform.tfvars.example # Example variable values

BusAlert/                    # Existing iOS/watchOS project (modified)
├── BusAlertKit/             # Shared framework (modified)
│   ├── Models/              # Keep: Reminder, Route, Stop, etc.
│   ├── Services/
│   │   ├── BackendAPIService.swift    # NEW: replaces TDXService
│   │   ├── iCloudSyncService.swift    # Keep
│   │   ├── CacheService.swift         # Keep (local static cache)
│   │   └── AppAttestService.swift     # NEW: App Attest management
│   └── Utilities/
│       ├── RushAdvisor.swift          # Keep (uses MKDirections time)
│       └── DistanceCalculator.swift   # Modified: MKDirections primary, Haversine fallback
├── BusAlertApp/
│   ├── Services/
│   │   ├── NotificationService.swift  # Keep
│   │   ├── SpeechService.swift        # Keep
│   │   ├── ReminderMonitor.swift      # Modified: uses BackendAPIService
│   │   ├── LocationService.swift      # Keep
│   │   └── BackgroundTaskService.swift # Modified: queries backend
│   ├── ViewModels/                    # Modified: use BackendAPIService
│   └── Views/                         # Minimal changes
└── BusAlertWatch/                     # Minimal changes
```

**Structure Decision**: Mobile + API 結構。後端為獨立的 `backend/` 目錄，App 端沿用現有 `BusAlert/` 目錄但替換 TDX 相關服務為 BackendAPIService。

### Post-Phase 1 Gate (Re-evaluation)

| 原則 | 狀態 | 說明 |
|------|------|------|
| I. 程式碼品質 | PASS | 後端專案結構清晰：routers/services/models/middleware 分層。TDX 內部模型與 API response 模型分離（data-model.md）。Pydantic v2 alias_generator 自動處理 TDX PascalCase 映射，減少重複邏輯。 |
| II. 測試標準 | PASS | 三層測試策略完整定義：unit（test_tdx_client, test_cache, test_models）、integration（test_routes_api, test_stops_api, test_arrivals_api）、contract（test_openapi_schema）。quickstart.md 記載 pytest + ruff 工作流。 |
| III. 使用者體驗一致性 | PASS | backend-api.md 定義統一錯誤回應格式（error_code/message/detail），App 可據此顯示繁體中文友善訊息。Cache-Control header 規範確保 App 本機快取行為一致。 |
| IV. 效能要求 | PASS | Redis TTL 策略明確（24h 靜態 / 30s 動態），stampede protection 避免快取擊穿。Rate limiting 規格完整（30/60/120 req/min）。API response 快取與 Cache-Control header 對齊。 |
| 語言與文件規範 | PASS | data-model.md、backend-api.md、quickstart.md 皆以繁體中文撰寫。Python model 欄位使用 snake_case，Swift model 使用 camelCase。 |
| 開發工作流程 | PASS | quickstart.md 定義完整 Test-First 開發流程（撰寫測試 → 確認失敗 → 實作 → 確認通過 → Lint）。 |

**Gate Result**: PASS — Phase 1 設計產出與 constitution 一致，無違規項目。

## Complexity Tracking

No constitution violations to justify.
