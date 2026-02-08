# 快速開始：架構重構 - FastAPI 後端服務

**功能分支**: `002-fastapi-backend`
**日期**: 2025-02-08

## 前置需求

### 後端開發

| 工具 | 版本 | 安裝方式 |
|------|------|---------|
| Python | 3.11+ | `brew install python@3.12` |
| Redis | 7.x | `brew install redis` |
| Docker | 24+ | Docker Desktop for Mac |
| AWS CLI | 2.x | `brew install awscli` |
| Terraform | 1.6+ | `brew install terraform` |

### App 端開發

| 工具 | 版本 | 說明 |
|------|------|------|
| Xcode | 15.0+ | iOS 17 / watchOS 10 SDK |
| Swift | 5.9+ | 隨 Xcode 安裝 |
| SwiftLint | Latest | `brew install swiftlint` |

### TDX API 金鑰

1. 前往 [TDX 會員中心](https://tdx.transportdata.tw/) 註冊帳號
2. 建立 API 應用程式，取得 `Client ID` 和 `Client Secret`
3. 設定為環境變數（見下方）

---

## 後端服務設定

### 1. 建立 Python 虛擬環境

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
pip install -r requirements-dev.txt
```

### 2. 環境變數

建立 `backend/.env`：

```bash
# TDX API
TDX_CLIENT_ID=your_client_id
TDX_CLIENT_SECRET=your_client_secret

# Redis
REDIS_URL=redis://localhost:6379/0

# App Attest
ATTEST_ENVIRONMENT=development  # development | production
ATTEST_BYPASS=true              # 開發環境繞過 App Attest 驗證

# Server
HOST=0.0.0.0
PORT=8000
DEBUG=true
LOG_LEVEL=debug

# AWS (部署用)
AWS_REGION=ap-northeast-1
```

### 3. 啟動 Redis

```bash
# 使用 Homebrew
brew services start redis

# 或使用 Docker
docker run -d --name redis -p 6379:6379 redis:7-alpine
```

### 4. 啟動後端服務

```bash
cd backend
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

**驗證**:
```bash
# 健康檢查
curl http://localhost:8000/api/v1/health

# 搜尋路線（開發環境免認證）
curl "http://localhost:8000/api/v1/routes/Taipei?keyword=307"
```

### 5. 執行測試

```bash
cd backend

# 全部測試
pytest

# 帶覆蓋率
pytest --cov=app --cov-report=term-missing

# 僅單元測試
pytest tests/unit/

# 僅整合測試（需 Redis）
pytest tests/integration/

# Lint
ruff check app/
ruff format --check app/
```

---

## App 端設定

### 1. 設定後端 API URL

在 `BusAlertKit/Services/BackendAPIService.swift` 中設定：

```swift
enum BackendConfig {
    #if DEBUG
    static let baseURL = URL(string: "http://localhost:8000/api/v1")!
    #else
    static let baseURL = URL(string: "https://api.busalert.example.com/api/v1")!
    #endif
}
```

### 2. 建置與執行

```bash
# 使用 Xcode
open BusAlert.xcodeproj
# 選擇 iPhone 模擬器 → ⌘R

# 或使用 xcodebuild
xcodebuild -scheme BusAlert -configuration Debug \
    -destination 'platform=iOS Simulator,name=iPhone 15'
```

### 3. 執行 App 端測試

```bash
# SPM 測試（單元測試 + 整合測試）
cd BusAlert
swift test

# 或使用 xcodebuild
xcodebuild test -scheme BusAlert \
    -destination 'platform=iOS Simulator,name=iPhone 15'
```

---

## Docker 開發環境

### docker-compose.yml

```yaml
version: '3.8'
services:
  api:
    build: ./backend
    ports:
      - "8000:8000"
    environment:
      - REDIS_URL=redis://redis:6379/0
      - TDX_CLIENT_ID=${TDX_CLIENT_ID}
      - TDX_CLIENT_SECRET=${TDX_CLIENT_SECRET}
      - ATTEST_ENVIRONMENT=development
      - ATTEST_BYPASS=true
      - DEBUG=true
    depends_on:
      - redis
    volumes:
      - ./backend/app:/app/app  # Hot reload

  redis:
    image: redis:7-alpine
    ports:
      - "6379:6379"
```

```bash
# 啟動
docker-compose up -d

# 查看日誌
docker-compose logs -f api

# 停止
docker-compose down
```

---

## 部署（AWS）

### 前置設定

```bash
# 設定 AWS credentials
aws configure

# 初始化 Terraform（首次使用）
cd infra
terraform init

# 預覽變更
terraform plan -var-file=terraform.tfvars
```

### 部署

```bash
cd infra
terraform apply -var-file=terraform.tfvars
```

### CI/CD

Push 到 `main` 分支會自動透過 GitHub Actions 觸發部署流程：
1. 執行 pytest + ruff
2. `terraform plan` 預覽基礎設施變更（僅 infra/ 有變更時）
3. Build Docker image → Push to ECR
4. `terraform apply` 套用基礎設施變更
5. Update ECS service (rolling deployment)

---

## 開發工作流程

### 後端 (Python)

1. 撰寫測試 (`tests/unit/test_*.py`)
2. 執行測試確認失敗 (`pytest tests/unit/test_new_feature.py`)
3. 實作功能 (`app/...`)
4. 執行測試確認通過 (`pytest`)
5. Lint 檢查 (`ruff check app/ && ruff format app/`)

### App 端 (Swift)

1. 撰寫測試 (`BusAlertTests/UnitTests/...`)
2. 執行測試確認失敗 (`swift test`)
3. 實作功能
4. 執行測試確認通過 (`swift test`)
5. Lint 檢查 (`swiftlint`)

---

## 常見問題

### Q: TDX API 回傳 401？
A: Token 可能已過期。確認 `TDX_CLIENT_ID` 和 `TDX_CLIENT_SECRET` 正確。後端會自動重新取得 token。

### Q: Redis 連線失敗？
A: 確認 Redis 已啟動：`redis-cli ping` 應回傳 `PONG`。

### Q: App Attest 在模擬器失敗？
A: 開發環境設定 `ATTEST_BYPASS=true` 即可繞過驗證。App Attest 僅在實機上支援。

### Q: MKDirections 回傳錯誤？
A: 模擬器支援 MKDirections，但需要網路連線。錯誤時 App 會自動退回 Haversine 估算。

### Q: 如何測試後端 API？
A: 可使用 Swagger UI：`http://localhost:8000/docs`（FastAPI 自動產生）。

---

## 下一步

1. 執行 `/speckit.tasks` 產生任務清單
2. 依照任務清單實作功能（Test-First）
3. 完成後執行 `/speckit.analyze` 進行品質檢查
