# Tasks: 架構重構 - FastAPI 後端服務

**Input**: Design documents from `/specs/002-fastapi-backend/`
**Prerequisites**: plan.md (required), spec.md (required), research.md, data-model.md, contracts/backend-api.md, quickstart.md

**Tests**: The spec mandates Test-First development (constitution II, quickstart.md workflow). Test tasks are included per phase.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story. Backend tasks come first (US1-US3 backend), then App-side tasks follow (US1-US4 App).

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3, US4)
- Include exact file paths in descriptions

## Path Conventions

- **Backend**: `backend/` at repository root
- **App**: `BusAlert/` at repository root (existing iOS/watchOS project)

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Backend project initialization, dependencies, and configuration

- [ ] T001 Create backend project directory structure per plan.md: `backend/app/{models,routers,services,middleware}/`, `backend/tests/{unit,integration,contract}/`
- [ ] T002 Create `backend/pyproject.toml` with project metadata, ruff config, and pytest config
- [ ] T003 [P] Create `backend/requirements.txt` with production dependencies: fastapi, uvicorn, httpx, redis, pydantic, pydantic-settings, structlog, tenacity, cbor2, cryptography
- [ ] T004 [P] Create `backend/requirements-dev.txt` with dev dependencies: pytest, pytest-asyncio, pytest-cov, fakeredis, httpx (test client), ruff
- [ ] T005 Create `backend/app/config.py` with Pydantic BaseSettings loading env vars: TDX_CLIENT_ID, TDX_CLIENT_SECRET, REDIS_URL, ATTEST_ENVIRONMENT, ATTEST_BYPASS, HOST, PORT, DEBUG, LOG_LEVEL per quickstart.md
- [ ] T006 Create `backend/.env.example` with all environment variables documented per quickstart.md
- [ ] T007 [P] Create `backend/Dockerfile` for FastAPI service (Python 3.12-slim, uvicorn entrypoint)
- [ ] T008 [P] Create `docker-compose.yml` at repository root with api and redis services per quickstart.md

**Checkpoint**: Backend project scaffolding complete, `pip install -r requirements.txt` succeeds.

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core infrastructure services that ALL user stories depend on. MUST complete before any user story work.

**CRITICAL**: No user story work can begin until this phase is complete.

### Tests for Foundation

- [ ] T009 [P] Write unit tests for TDX token manager in `backend/tests/unit/test_tdx_auth.py`: test token fetch, test proactive refresh at 90% lifetime, test double-check locking, test 401 invalidation
- [ ] T010 [P] Write unit tests for Redis cache service in `backend/tests/unit/test_cache.py`: test get_or_fetch cache hit, cache miss, stampede protection with SET NX EX, TTL correctness (86400s static, 30s dynamic)
- [ ] T011 [P] Write unit tests for Pydantic models in `backend/tests/unit/test_models.py`: test TDX PascalCase → snake_case parsing (TDXRoute, TDXStop, TDXEstimatedArrival, NameType with Zh_tw alias), test API response models (RouteResponse, StopResponse, ArrivalResponse, ErrorResponse), test from_tdx() conversion
- [ ] T012 [P] Write unit tests for TDX client in `backend/tests/unit/test_tdx_client.py`: test get_routes, test get_stops, test get_arrivals, test retry on timeout/5xx, test 401 token refresh retry

### Implementation for Foundation

- [ ] T013 [P] Create ErrorResponse model in `backend/app/models/error.py` with error_code, message, detail fields and error code constants (INVALID_REQUEST, ATTEST_REQUIRED, ATTEST_INVALID, ROUTE_NOT_FOUND, RATE_LIMITED, TDX_UNAVAILABLE, SERVER_ERROR) per data-model.md
- [ ] T014 [P] Create TDX internal models in `backend/app/models/tdx.py`: TDXBaseModel with alias_generator=to_pascal, NameType with Field(alias="Zh_tw"), TDXRoute, StopPosition, TDXStop, TDXStopOfRoute, TDXEstimatedArrival per data-model.md
- [ ] T015 [P] Create API response models: RouteResponse in `backend/app/models/route.py`, StopResponse and StopOfRouteResponse in `backend/app/models/stop.py`, ArrivalResponse in `backend/app/models/arrival.py` — each with from_tdx() classmethod per data-model.md
- [ ] T016 Implement TDX OAuth 2.0 token manager in `backend/app/services/tdx_auth.py`: singleton TDXTokenManager with asyncio.Lock, time.monotonic() tracking, 90% lifetime proactive refresh, double-check pattern, invalidate() method per research.md
- [ ] T017 Implement Redis cache service in `backend/app/services/cache.py`: CacheService with get_or_fetch (cache-aside pattern), stampede protection via SET NX EX, structured key naming (tdx:routes:{city}, tdx:stops:{city}:{route}, tdx:eta:{city}:{route}), two-tier TTL (STATIC_TTL=86400, DYNAMIC_TTL=30) per research.md
- [ ] T018 Implement TDX API client in `backend/app/services/tdx_client.py`: TDXClient using long-lived httpx.AsyncClient, tenacity retry (3 attempts, exponential 1s/2s/4s), 401 token refresh, methods for get_routes(city), get_stops(city, route), get_arrivals(city, route) per research.md
- [ ] T019 Create FastAPI app entry point in `backend/app/main.py`: lifespan context manager initializing httpx.AsyncClient (connect=5s, read=10s, max_connections=100, keepalive=20), TDXTokenManager, Redis client, TDXClient on app.state; configure structlog JSON logging; include API v1 router prefix per research.md
- [ ] T020 Create dependency injection functions in `backend/app/dependencies.py`: get_tdx_client, get_redis, get_cache_service, get_bus_service using Depends() chain and app.state singletons per research.md
- [ ] T021 Implement global error handler and HTTPException overrides in `backend/app/main.py`: catch TDX errors → 502 TDX_UNAVAILABLE, validation errors → 400 INVALID_REQUEST, unhandled → 500 SERVER_ERROR; include detail only when DEBUG=true per contracts/backend-api.md

**Checkpoint**: Foundation ready — `pytest backend/tests/unit/` passes. Cache, TDX client, models, and error handling all functional.

---

## Phase 3: User Story 1 — 路線搜尋與到站資訊查詢 (Priority: P1) MVP

**Goal**: Users can search bus routes, view stops, and see real-time arrival estimates via the backend API. This phase covers both the backend endpoints and the App-side BackendAPIService integration.

**Independent Test**: `curl "http://localhost:8000/api/v1/routes/Taipei?keyword=307"` returns route list; `curl "http://localhost:8000/api/v1/routes/Taipei/307/stops"` returns stops; `curl "http://localhost:8000/api/v1/arrivals/Taipei/307"` returns arrival estimates.

### Tests for User Story 1

- [ ] T022 [P] [US1] Write integration tests for routes API in `backend/tests/integration/test_routes_api.py`: test GET /api/v1/routes/{city} with keyword, test pagination (limit/offset, X-Total-Count header), test invalid city → 400, test Cache-Control: max-age=3600 header, test TDX unavailable → 502
- [ ] T023 [P] [US1] Write integration tests for stops API in `backend/tests/integration/test_stops_api.py`: test GET /api/v1/routes/{city}/{route_name}/stops returns direction 0 and 1, test 404 for unknown route, test Cache-Control: max-age=3600 header
- [ ] T024 [P] [US1] Write integration tests for arrivals API in `backend/tests/integration/test_arrivals_api.py`: test GET /api/v1/arrivals/{city}/{route_name}, test stop_id and direction query filters, test Cache-Control: max-age=15 header, test 404 for unknown route
- [ ] T025 [P] [US1] Write integration test for health endpoint in `backend/tests/integration/test_health_api.py`: test GET /api/v1/health returns status/redis/tdx/version/timestamp, test 503 when Redis or TDX unreachable

### Backend Implementation for User Story 1

- [ ] T026 [US1] Implement routes router in `backend/app/routers/routes.py`: GET /routes/{city} with keyword query param, limit/offset pagination, X-Total-Count header, city validation (Taipei, NewTaipei, Taoyuan, InterCity), Cache-Control: max-age=3600 per contracts/backend-api.md
- [ ] T027 [US1] Implement stops router in `backend/app/routers/stops.py`: GET /routes/{city}/{route_name}/stops returning list[StopOfRouteResponse] grouped by direction (0=去程, 1=返程), Cache-Control: max-age=3600 per contracts/backend-api.md
- [ ] T028 [US1] Implement arrivals router in `backend/app/routers/arrivals.py`: GET /arrivals/{city}/{route_name} with optional stop_id and direction query params, Cache-Control: max-age=15 must-revalidate per contracts/backend-api.md
- [ ] T029 [US1] Implement health router in `backend/app/routers/health.py`: GET /health checking Redis connectivity and TDX reachability, returning version and timestamp, 200 for healthy / 503 for degraded per contracts/backend-api.md
- [ ] T030 [US1] Register all routers in `backend/app/main.py` with /api/v1 prefix and wire dependency injection

### App-Side Implementation for User Story 1

- [ ] T031 [P] [US1] Create BackendAPIService in `BusAlert/BusAlertKit/Services/BackendAPIService.swift`: URLSession-based HTTP client with base URL config (DEBUG: localhost:8000, RELEASE: production URL), methods for searchRoutes(city, keyword), getStops(city, routeName), getArrivals(city, routeName, stopId?, direction?), JSON decoding with snake_case key strategy
- [ ] T032 [P] [US1] Update Route model in `BusAlert/BusAlertKit/Models/` to match backend API response (id, routeNumber, routeName, departureStop, destinationStop, city) with Codable conformance per data-model.md
- [ ] T033 [P] [US1] Update Stop model in `BusAlert/BusAlertKit/Models/` to match backend API response (id, stopName, latitude, longitude, stopSequence, direction) with coordinate computed property per data-model.md
- [ ] T034 [P] [US1] Update ArrivalEstimation model in `BusAlert/BusAlertKit/Models/` to match backend API response per data-model.md
- [ ] T035 [US1] Update App ViewModels to use BackendAPIService instead of direct TDX calls: route search, stop listing, and arrival display ViewModels in `BusAlert/BusAlertApp/ViewModels/`
- [ ] T036 [US1] Implement error handling in BackendAPIService: map HTTP status codes to user-friendly error messages per ErrorResponse format (400→INVALID_REQUEST, 502→TDX_UNAVAILABLE, etc.), expose retry capability per FR-009
- [ ] T037 [US1] Implement local static data cache in App using Cache-Control headers: cache routes and stops responses (max-age=3600) for offline display per FR-010

**Checkpoint**: Backend API serves route search, stops, and arrivals. App displays data from backend. Health check works. `pytest backend/tests/` passes.

---

## Phase 4: User Story 2 — 進站提醒通知 (Priority: P2)

**Goal**: Users receive local notifications (vibration/notification/speech) when a bus is approaching their stop, driven by periodic backend API queries.

**Independent Test**: User sets a reminder for a route/stop, App periodically queries backend for arrival estimates, and fires a local notification when the bus reaches the configured advance-stop threshold.

### Implementation for User Story 2

- [ ] T038 [P] [US2] Update ReminderMonitor in `BusAlert/BusAlertApp/Services/ReminderMonitor.swift` to use BackendAPIService for arrival queries instead of direct TDX calls: fetch arrival estimates from GET /arrivals/{city}/{route} with stop_id and direction filters
- [ ] T039 [US2] Update BackgroundTaskService in `BusAlert/BusAlertApp/Services/BackgroundTaskService.swift` to schedule Background App Refresh tasks that query backend API for active reminders' arrival status per FR-004
- [ ] T040 [US2] Integrate NotificationService and SpeechService with updated ReminderMonitor: trigger local notification, vibration, and/or speech based on NotificationPreferences when bus arrives at advance-stop threshold per FR-003
- [ ] T041 [US2] Handle backend error responses in reminder monitoring: when API returns 502/503, skip update and retry on next cycle; when 429 (rate limited), respect Retry-After header per edge cases

**Checkpoint**: Active reminder triggers local notification when backend reports bus at configured advance stops. Background refresh works.

---

## Phase 5: User Story 3 — 趕車倒數模式 (Priority: P3)

**Goal**: Users see a countdown timer with walking distance/time (via MKDirections) and rush advice comparing walk time to bus arrival time.

**Independent Test**: User activates countdown mode, App shows bus ETA from backend + walking distance/time from MKDirections + rush advice (relaxed/normal/hurry/run/unlikely).

### Implementation for User Story 3

- [ ] T042 [P] [US3] Update DistanceCalculator in `BusAlert/BusAlertKit/Utilities/DistanceCalculator.swift`: implement RouteCalculating protocol, MKDirections primary with cache (50m iOS/75m watchOS movement threshold, 30s/60s min interval, 120s max cache age, 5s/3s timeout), Haversine fallback with 1.4x multiplier and 4.5 km/h speed per research.md
- [ ] T043 [P] [US3] Update RushAdvisor in `BusAlert/BusAlertKit/Utilities/RushAdvisor.swift` to use MKDirections travel time (instead of Haversine-only): compare walkTime vs arrivalTime to produce RushAdvice (relaxed <0.5x, normal <0.8x, hurry <1.0x, run <1.3x, unlikely >=1.3x) per data-model.md
- [ ] T044 [US3] Update countdown mode ViewModel to combine BackendAPIService arrival data with DistanceCalculator walking estimates: periodic refresh (15s cycle), update rush advice on location or bus position change per FR-006/FR-007
- [ ] T045 [US3] Implement screen always-on (idleTimerDisabled) in countdown mode View, with one-tap close button per FR-008
- [ ] T046 [US3] Handle MKDirections failure gracefully in countdown View: show Haversine estimate with "預估值" label when MKDirections unavailable, show "定位精度較低" when location accuracy is poor per edge cases

**Checkpoint**: Countdown mode shows bus arrival ETA + walking distance + rush advice. MKDirections works with Haversine fallback.

---

## Phase 6: User Story 4 — 提醒設定管理與 iCloud 同步 (Priority: P4)

**Goal**: Users save, edit, delete reminder settings with iCloud sync across iOS and watchOS devices.

**Independent Test**: User creates a reminder, marks as favorite, edits advance stops, sees changes synced on another device.

### Implementation for User Story 4

- [ ] T047 [P] [US4] Update Reminder model in `BusAlert/BusAlertKit/Models/` to match data-model.md: routeId, stopId, routeName, stopName, advanceStops (1|2), notificationPreferences, isFavorite, isActive, createdAt, updatedAt with validation rules
- [ ] T048 [US4] Verify iCloudSyncService in `BusAlert/BusAlertKit/Services/iCloudSyncService.swift` works with updated Reminder model: CRUD operations via NSUbiquitousKeyValueStore, sync conflict resolution per FR-005
- [ ] T049 [US4] Update reminder management Views to support create/edit/delete workflows with favorite toggle and quick-activate from favorites list per acceptance criteria
- [ ] T050 [US4] Handle iCloud unavailability: detect when iCloud is not signed in, store reminders locally, show prompt to enable iCloud sync per edge cases

**Checkpoint**: Reminders persist via iCloud, sync across devices, support CRUD and favorites.

---

## Phase 7: Security & Middleware (Cross-Cutting)

**Purpose**: App Attest authentication and rate limiting — affects all API endpoints.

### Tests for Security

- [ ] T051 [P] Write unit tests for App Attest middleware in `backend/tests/unit/test_attest.py`: test challenge generation, test attestation registration (CBOR decode, cert chain, nonce verification), test assertion verification (counter increment, signature check), test ATTEST_BYPASS=true in dev mode, test missing headers → 401
- [ ] T052 [P] Write unit tests for rate limiter in `backend/tests/unit/test_rate_limit.py`: test per-device rate limits (30/30/60/120 req/min per endpoint type), test 429 response with Retry-After header, test different device IDs are independent

### Backend Implementation

- [ ] T053 Implement App Attest middleware in `backend/app/middleware/attest.py`: challenge endpoint (GET /attest/challenge), registration endpoint (POST /attest/register) with CBOR decode + cert chain verification, assertion verification middleware checking X-Device-ID, X-Attest-Assertion, X-Attest-Challenge headers, counter tracking, ATTEST_BYPASS env var for dev per research.md and contracts/backend-api.md
- [ ] T054 Implement rate limiting middleware in `backend/app/middleware/rate_limit.py`: per-device (X-Device-ID) sliding window rate limits using Redis (routes: 30/min, stops: 30/min, arrivals: 60/min, global: 120/min), 429 response with Retry-After header per contracts/backend-api.md
- [ ] T055 Register attest and rate limit middleware in `backend/app/main.py`, add attest router for /api/v1/attest/ endpoints, exclude /health from authentication per contracts/backend-api.md

### App-Side Implementation

- [ ] T056 [P] Create AppAttestService in `BusAlert/BusAlertKit/Services/AppAttestService.swift`: key generation via DCAppAttestService.shared.generateKey(), challenge fetch from backend, attestKey for registration, generateAssertion for per-request signing per FR-011a/FR-011b and research.md
- [ ] T057 Integrate AppAttestService with BackendAPIService in `BusAlert/BusAlertKit/Services/BackendAPIService.swift`: attach X-Device-ID (identifierForVendor), X-Attest-Assertion, X-Attest-Challenge headers to all API requests; handle 401 ATTEST_REQUIRED by re-registering per FR-011a

**Checkpoint**: All API endpoints (except /health) require valid App Attest. Rate limiting enforced per device. App authenticates via App Attest.

---

## Phase 8: Polish & Cross-Cutting Concerns

**Purpose**: Deployment, CI/CD, observability, and final validation.

- [ ] T058 [P] Create `backend/.github/workflows/ci.yml`: pytest + ruff on PR, `terraform plan` on infra changes, Docker build + ECR push + ECS deploy on main merge, `terraform apply` for infra changes on main merge, OIDC authentication per quickstart.md CI/CD section
- [ ] T059 [P] Configure structlog JSON output format in `backend/app/main.py` for CloudWatch Logs ingestion per FR-019a
- [ ] T060 [P] Write contract test validating OpenAPI schema in `backend/tests/contract/test_openapi_schema.py`: verify all endpoints match contracts/backend-api.md (paths, response models, error codes, headers)
- [ ] T063 [P] Create Terraform infrastructure in `infra/`: VPC (public/private subnets, NAT Gateway), ECS Fargate cluster + service + task definition + ALB, ElastiCache Redis, ECR repository, IAM roles, security groups, S3 backend for state + DynamoDB lock table, `variables.tf` and `terraform.tfvars.example` per research.md AWS deployment architecture
- [ ] T064 [P] Add CloudWatch resources to Terraform (`infra/cloudwatch.tf`): log group for ECS, API response time p95 alarm (threshold 500ms per SC-002), 5xx error rate alarm (>1%), TDX source availability alarm, Redis connectivity alarm, service uptime monitoring (target 99.5% per SC-004) per FR-019b
- [ ] T065 [P] Create load test script (locust or equivalent) validating backend handles 2x expected concurrent traffic: test all API endpoints under sustained load, verify p95 latency stays within SC-002 threshold, verify rate limiting functions correctly under pressure per constitution IV
- [ ] T061 Run full test suite: `pytest backend/tests/ --cov=app --cov-report=term-missing` and `ruff check backend/app/ && ruff format --check backend/app/`
- [ ] T062 Validate quickstart.md end-to-end: start Redis, start backend, run health check, search routes, query stops, query arrivals per quickstart.md verification steps

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies — can start immediately
- **Foundational (Phase 2)**: Depends on Setup completion — BLOCKS all user stories
- **US1 (Phase 3)**: Depends on Foundational (Phase 2) — MVP target
- **US2 (Phase 4)**: Depends on US1 backend (T026-T030) + App BackendAPIService (T031)
- **US3 (Phase 5)**: Depends on US1 backend (T026-T030) + App BackendAPIService (T031)
- **US4 (Phase 6)**: Can start after Foundational — independent of backend, uses existing iCloud service
- **Security (Phase 7)**: Can start after Foundational — independent of user story implementation, but integration testing requires US1 endpoints
- **Polish (Phase 8)**: Depends on all prior phases being complete

### User Story Dependencies

- **US1 (P1)**: Can start after Phase 2 — no dependencies on other stories. **MVP scope.**
- **US2 (P2)**: Requires US1 backend endpoints + BackendAPIService (T031) to query arrivals
- **US3 (P3)**: Requires US1 backend endpoints + BackendAPIService (T031) to query arrivals; independent of US2
- **US4 (P4)**: Can start after Phase 2 — fully App-side, no backend dependency beyond model alignment

### Within Each Phase

- Tests MUST be written and FAIL before implementation
- Models before services
- Services before routers/endpoints
- Backend before App-side integration (for API-dependent stories)

### Parallel Opportunities

- T003/T004 (requirements files) can run in parallel
- T007/T008 (Docker files) can run in parallel
- T009/T010/T011/T012 (all foundation tests) can run in parallel
- T013/T014/T015 (all models) can run in parallel
- T022/T023/T024/T025 (all US1 integration tests) can run in parallel
- T031/T032/T033/T034 (App-side BackendAPIService + models) can run in parallel
- T042/T043 (DistanceCalculator + RushAdvisor) can run in parallel
- T051/T052 (security tests) can run in parallel
- T058/T059/T060 (CI/CD, logging, contract tests) can run in parallel
- US3 and US4 can be worked on in parallel after US1 completes

---

## Parallel Example: Phase 2 Foundation

```bash
# Launch all foundation tests in parallel:
Task: "Write unit tests for TDX token manager in backend/tests/unit/test_tdx_auth.py"
Task: "Write unit tests for Redis cache service in backend/tests/unit/test_cache.py"
Task: "Write unit tests for Pydantic models in backend/tests/unit/test_models.py"
Task: "Write unit tests for TDX client in backend/tests/unit/test_tdx_client.py"

# Then launch all models in parallel:
Task: "Create ErrorResponse model in backend/app/models/error.py"
Task: "Create TDX internal models in backend/app/models/tdx.py"
Task: "Create API response models in backend/app/models/{route,stop,arrival}.py"
```

## Parallel Example: User Story 1

```bash
# Launch all US1 integration tests in parallel:
Task: "Write integration tests for routes API in backend/tests/integration/test_routes_api.py"
Task: "Write integration tests for stops API in backend/tests/integration/test_stops_api.py"
Task: "Write integration tests for arrivals API in backend/tests/integration/test_arrivals_api.py"
Task: "Write integration test for health endpoint in backend/tests/integration/test_health_api.py"

# Then launch all App-side models in parallel:
Task: "Create BackendAPIService in BusAlert/BusAlertKit/Services/BackendAPIService.swift"
Task: "Update Route model in BusAlert/BusAlertKit/Models/"
Task: "Update Stop model in BusAlert/BusAlertKit/Models/"
Task: "Update ArrivalEstimation model in BusAlert/BusAlertKit/Models/"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup
2. Complete Phase 2: Foundational (CRITICAL — blocks all stories)
3. Complete Phase 3: User Story 1 (backend endpoints + App integration)
4. **STOP and VALIDATE**: `curl` backend endpoints, verify App displays data from backend
5. Deploy backend to Docker / local environment for demo

### Incremental Delivery

1. Phase 1 + Phase 2 → Foundation ready
2. Phase 3 (US1) → Test independently → MVP ready
3. Phase 4 (US2) → Reminder notifications working → Deploy
4. Phase 5 (US3) → Countdown mode with MKDirections → Deploy
5. Phase 6 (US4) → iCloud sync complete → Deploy
6. Phase 7 → Security hardened with App Attest + rate limiting → Production ready
7. Phase 8 → CI/CD, observability, final validation → Launch

### Parallel Team Strategy

With multiple developers:

1. Team completes Setup + Foundational together
2. Once Foundational is done:
   - Developer A: US1 Backend (T022-T030)
   - Developer B: US1 App-side (T031-T037) — can start models in parallel, waits for backend for integration
3. Once US1 is done:
   - Developer A: US2 (T038-T041) + US3 backend queries
   - Developer B: US3 (T042-T046) — MKDirections work is independent
   - Developer C: US4 (T047-T050) — fully App-side
   - Developer D: Phase 7 Security (T051-T057) — parallel to user stories
4. Phase 8 after all stories integrate

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- Each user story should be independently completable and testable
- Verify tests fail before implementing
- Commit after each task or logical group
- Stop at any checkpoint to validate story independently
- Backend uses Python snake_case; App uses Swift camelCase — JSON key strategy handles conversion
- All TDX data goes through backend; App MUST NOT import or call TDX directly (FR-011, SC-005)
