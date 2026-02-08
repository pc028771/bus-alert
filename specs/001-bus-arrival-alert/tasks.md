# 任務清單：公車進站提醒

**輸入**: 設計文件 `/specs/001-bus-arrival-alert/`
**必要文件**: plan.md, spec.md, research.md, data-model.md, contracts/

**測試**: 章程要求 Test-First 開發，核心業務邏輯需達 80%+ 測試覆蓋率。

**組織方式**: 任務依使用者故事分組，支援獨立實作與測試。

## 格式說明: `[ID] [P?] [Story?] 描述`

- **[P]**: 可平行執行（不同檔案、無相依性）
- **[Story]**: 所屬使用者故事（US1, US2, US3）
- 包含確切檔案路徑

## 路徑慣例

```text
BusAlert/
├── BusAlertApp/          # iOS App
├── BusAlertWatch/        # WatchOS App
├── BusAlertKit/          # 共享模組
└── BusAlertTests/        # 測試
```

---

## Phase 1: Setup (專案初始化)

**目的**: 建立專案結構與基本設定

- [x] T001 使用 Xcode 建立 BusAlert 多平台專案（iOS + WatchOS）
- [x] T002 建立 BusAlertKit 共享 Framework Target
- [x] T003 [P] 配置 SwiftLint 並加入 .swiftlint.yml 設定檔
- [x] T004 [P] 建立 Config.xcconfig 設定檔存放 TDX API 憑證
- [x] T005 [P] 設定 iOS App Capabilities (Background Modes, iCloud, Push Notifications)
- [x] T006 [P] 設定 WatchOS App Capabilities (Background Modes)
- [x] T007 配置 Info.plist 加入 BGTaskSchedulerPermittedIdentifiers

---

## Phase 2: Foundational (基礎建設)

**目的**: 所有使用者故事共用的核心基礎設施

**⚠️ 重要**: 此階段完成前，不可開始任何使用者故事

### 共享資料模型 (BusAlertKit)

- [x] T008 [P] 建立 City enum 在 BusAlertKit/Models/City.swift
- [x] T009 [P] 建立 RouteType enum 在 BusAlertKit/Models/RouteType.swift
- [x] T010 [P] 建立 StopStatus enum 在 BusAlertKit/Models/StopStatus.swift
- [x] T011 [P] 建立 NotificationPreferences struct 在 BusAlertKit/Models/NotificationPreferences.swift
- [x] T012 建立 Route model 在 BusAlertKit/Models/Route.swift
- [x] T013 建立 Stop model 在 BusAlertKit/Models/Stop.swift
- [x] T014 建立 RouteStop model 在 BusAlertKit/Models/RouteStop.swift
- [x] T015 建立 ArrivalEstimation model 在 BusAlertKit/Models/ArrivalEstimation.swift
- [x] T016 建立 Reminder model 在 BusAlertKit/Models/Reminder.swift

### 核心服務 (BusAlertKit)

- [x] T017 實作 TDXAuthService (OAuth Token 管理) 在 BusAlertKit/Services/TDXAuthService.swift
- [x] T018 實作 TDXService (API 呼叫與解析) 在 BusAlertKit/Services/TDXService.swift
- [x] T019 [P] 實作 CacheService (路線/站牌快取) 在 BusAlertKit/Services/CacheService.swift
- [x] T020 [P] 實作 iCloudSyncService (NSUbiquitousKeyValueStore) 在 BusAlertKit/Services/iCloudSyncService.swift

### 單元測試 (基礎服務)

- [x] T021 [P] 建立 TDXServiceTests 在 BusAlertTests/UnitTests/TDXServiceTests.swift
- [x] T022 [P] 建立 CacheServiceTests 在 BusAlertTests/UnitTests/CacheServiceTests.swift
- [x] T023 [P] 建立 ReminderTests 在 BusAlertTests/UnitTests/ReminderTests.swift

**檢查點**: 基礎建設完成，可開始使用者故事實作

---

## Phase 3: User Story 1 - 進站提醒通知 (Priority: P1) 🎯 MVP

**目標**: 使用者可設定公車進站提醒，在公車抵達指定提前站數時收到震動、通知或語音播報

**獨立測試方式**: 設定一班公車的提醒後，在公車進站前能收到通知

### 測試 (US1)

- [x] T024 [P] [US1] 建立 NotificationServiceTests 在 BusAlertTests/UnitTests/NotificationServiceTests.swift
- [x] T025 [P] [US1] 建立 SpeechServiceTests 在 BusAlertTests/UnitTests/SpeechServiceTests.swift
- [x] T026 [P] [US1] 建立 ReminderMonitorTests 在 BusAlertTests/UnitTests/ReminderMonitorTests.swift

### 服務實作 (US1)

- [x] T027 [US1] 實作 NotificationService (本機通知排程) 在 BusAlertApp/Services/NotificationService.swift
- [x] T028 [US1] 實作 SpeechService (AVSpeechSynthesizer) 在 BusAlertApp/Services/SpeechService.swift
- [x] T029 [US1] 實作 ReminderMonitor (提醒觸發邏輯) 在 BusAlertApp/Services/ReminderMonitor.swift
- [x] T030 [US1] 實作 BackgroundTaskService (BGTaskScheduler) 在 BusAlertApp/Services/BackgroundTaskService.swift

### ViewModel (US1)

- [x] T031 [US1] 實作 RouteSearchViewModel 在 BusAlertApp/ViewModels/RouteSearchViewModel.swift
- [x] T032 [US1] 實作 ReminderListViewModel 在 BusAlertApp/ViewModels/ReminderListViewModel.swift

### Views (US1)

- [x] T033 [P] [US1] 建立 RouteSearchView (路線搜尋) 在 BusAlertApp/Views/RouteSearchView.swift
- [x] T034 [P] [US1] 建立 StopSelectionView (站牌選擇) 在 BusAlertApp/Views/StopSelectionView.swift
- [x] T035 [US1] 建立 ReminderSettingsView (提醒設定) 在 BusAlertApp/Views/ReminderSettingsView.swift
- [x] T036 [US1] 建立 ReminderListView (提醒總覽) 在 BusAlertApp/Views/ReminderListView.swift
- [x] T037 [US1] 建立 ReminderDetailView (提醒詳情) 在 BusAlertApp/Views/ReminderDetailView.swift

### App 整合 (US1)

- [x] T038 [US1] 配置 App 進入點與 TabView 在 BusAlertApp/App/BusAlertApp.swift
- [x] T039 [US1] 實作通知點擊處理 (顯示到站詳情) 在 BusAlertApp/App/NotificationDelegate.swift
- [x] T040 [US1] 實作背景任務處理 (更新到站資訊) 在 BusAlertApp/App/AppDelegate.swift

### UI 測試 (US1)

- [x] T041 [US1] 建立 ReminderFlowTests (設定提醒流程) 在 BusAlertTests/UITests/ReminderFlowTests.swift

**檢查點**: 使用者故事 1 完成，可獨立測試進站提醒功能

---

## Phase 4: User Story 2 - 趕車倒數計時 (Priority: P2)

**目標**: 使用者可啟動趕車倒數模式，顯示公車位置、預計到達時間、使用者與站牌距離、趕路建議

**獨立測試方式**: 啟動倒數模式後，螢幕顯示公車位置、預計到達時間、距離、趕路建議

### 測試 (US2)

- [x] T042 [P] [US2] 建立 RushAdvisorTests 在 BusAlertTests/UnitTests/RushAdvisorTests.swift
- [x] T043 [P] [US2] 建立 LocationServiceTests 在 BusAlertTests/UnitTests/LocationServiceTests.swift
- [x] T044 [P] [US2] 建立 DistanceCalculatorTests 在 BusAlertTests/UnitTests/DistanceCalculatorTests.swift

### 工具類 (US2)

- [x] T045 [P] [US2] 實作 RushAdvisor (趕路建議演算法) 在 BusAlertKit/Models/RushAdvisor.swift
- [x] T046 [P] [US2] 實作 DistanceCalculator (距離計算) 在 BusAlertKit/Models/DistanceCalculator.swift

### 服務實作 (US2)

- [x] T047 [US2] 實作 LocationService (CoreLocation) 在 BusAlertApp/Services/LocationService.swift

### ViewModel (US2)

- [x] T048 [US2] 實作 CountdownViewModel 在 BusAlertApp/ViewModels/CountdownViewModel.swift

### Views (US2)

- [x] T049 [US2] 建立 CountdownView (趕車倒數主畫面) 在 BusAlertApp/Views/CountdownView.swift
- [x] T050 [US2] 建立 RushAdviceView (趕路建議顯示元件) 在 BusAlertApp/Views/Components/RushAdviceView.swift
- [x] T051 [US2] 建立 BusPositionView (公車位置顯示元件) 在 BusAlertApp/Views/Components/BusPositionView.swift
- [x] T052 [US2] 實作螢幕常亮功能 (UIApplication.shared.isIdleTimerDisabled) 在 CountdownView.swift

### UI 測試 (US2)

- [x] T053 [US2] 建立 CountdownFlowTests 在 BusAlertTests/UITests/CountdownFlowTests.swift

**檢查點**: 使用者故事 2 完成，可獨立測試趕車倒數功能

---

## Phase 5: User Story 3 - 提醒設定管理 (Priority: P3)

**目標**: 使用者可儲存、編輯、刪除常用提醒設定，設定透過 iCloud 同步

**獨立測試方式**: 可建立、編輯、刪除提醒設定，下次開啟 app 時看到已儲存的設定

### 測試 (US3)

- [x] T054 [P] [US3] 建立 iCloudSyncServiceTests 在 BusAlertTests/IntegrationTests/iCloudSyncServiceTests.swift

### 服務強化 (US3)

- [x] T055 [US3] 強化 iCloudSyncService 支援 CRUD 操作與衝突處理 在 BusAlertKit/Services/iCloudSyncService.swift
- [x] T056 [US3] 實作 ReminderRepository (本機 + iCloud 資料存取) 在 BusAlertApp/Services/ReminderRepository.swift

### Views (US3)

- [x] T057 [US3] 建立 FavoriteListView (常用提醒列表) 在 BusAlertApp/Views/FavoriteListView.swift
- [x] T058 [US3] 建立 EditReminderView (編輯提醒) 在 BusAlertApp/Views/EditReminderView.swift
- [x] T059 [US3] 加入刪除確認對話框 在 FavoriteListView.swift

### 整合 (US3)

- [x] T060 [US3] 更新 ReminderListViewModel 支援常用提醒快速啟用 在 BusAlertApp/ViewModels/ReminderListViewModel.swift

**檢查點**: 使用者故事 3 完成，可獨立測試提醒設定管理功能

---

## Phase 6: WatchOS App

**目的**: 實作 Apple Watch 版本，支援倒數顯示與接收提醒

### WatchOS 服務

- [x] T061 [P] 實作 WatchConnectivityService (iOS 端) 在 BusAlertApp/Services/WatchConnectivityService.swift
- [x] T062 [P] 實作 WatchConnectivityService (Watch 端) 在 BusAlertWatch/Services/WatchConnectivityService.swift

### WatchOS Views

- [x] T063 建立 WatchReminderListView 在 BusAlertWatch/Views/WatchReminderListView.swift
- [x] T064 建立 WatchCountdownView 在 BusAlertWatch/Views/WatchCountdownView.swift
- [x] T065 建立 WatchApp 進入點 在 BusAlertWatch/App/BusAlertWatchApp.swift

### WatchOS 整合

- [x] T066 配置 Watch App 的通知支援
- [x] T067 實作 Watch 與 iPhone 的提醒同步

**檢查點**: WatchOS App 完成，可獨立顯示倒數與接收通知

---

## Phase 7: Polish & Cross-Cutting Concerns

**目的**: 跨故事的改善與最終優化

- [x] T068 [P] 建立統一設計系統 (Color, Font, Spacing) 在 BusAlertApp/DesignSystem/
- [x] T069 [P] 加入 VoiceOver 無障礙支援
- [x] T070 [P] 加入動態字體支援 (Dynamic Type)
- [x] T071 實作錯誤處理 UI (網路錯誤、API 異常)
- [x] T072 實作 SettingsView (偏好設定) 在 BusAlertApp/Views/SettingsView.swift
- [x] T073 [P] 效能優化：使用 Instruments 檢查記憶體與 CPU
- [x] T074 [P] 程式碼清理與重構
- [x] T075 執行 quickstart.md 驗證流程

---

## 相依性與執行順序

### Phase 相依性

```
Phase 1 (Setup)
    │
    ▼
Phase 2 (Foundational) ──── 阻擋所有 User Stories
    │
    ├──▶ Phase 3 (US1: 進站提醒) 🎯 MVP
    │
    ├──▶ Phase 4 (US2: 趕車倒數)
    │
    ├──▶ Phase 5 (US3: 設定管理)
    │
    └──▶ Phase 6 (WatchOS)
              │
              ▼
         Phase 7 (Polish)
```

### 使用者故事相依性

| 故事 | 可開始時機 | 相依性 |
|------|-----------|--------|
| US1 (P1) | Phase 2 完成後 | 無，可作為 MVP 獨立交付 |
| US2 (P2) | Phase 2 完成後 | 無，但建議在 US1 後開發 |
| US3 (P3) | Phase 2 完成後 | 無，但建議在 US1 後開發 |
| WatchOS | Phase 2 完成後 | 建議 US1、US2 完成後開發 |

### 各故事內部順序

1. 測試 (若有) MUST 先寫並確認失敗
2. 模型 → 服務 → ViewModel → Views
3. 核心功能 → 整合 → UI 測試

---

## 平行執行範例

### Phase 2 (基礎建設) 平行任務

```bash
# 可同時執行的模型建立：
T008: City enum
T009: RouteType enum
T010: StopStatus enum
T011: NotificationPreferences struct

# 可同時執行的服務建立：
T019: CacheService
T020: iCloudSyncService

# 可同時執行的測試建立：
T021: TDXServiceTests
T022: CacheServiceTests
T023: ReminderTests
```

### Phase 3 (US1) 平行任務

```bash
# 可同時執行的測試：
T024: NotificationServiceTests
T025: SpeechServiceTests
T026: ReminderMonitorTests

# 可同時執行的 Views：
T033: RouteSearchView
T034: StopSelectionView
```

### Phase 4 (US2) 平行任務

```bash
# 可同時執行的測試：
T042: RushAdvisorTests
T043: LocationServiceTests
T044: DistanceCalculatorTests

# 可同時執行的工具類：
T045: RushAdvisor
T046: DistanceCalculator
```

---

## 實作策略

### MVP First (僅 User Story 1)

1. 完成 Phase 1: Setup
2. 完成 Phase 2: Foundational (關鍵阻擋點)
3. 完成 Phase 3: User Story 1
4. **驗證點**: 測試進站提醒功能是否正常運作
5. 可發布/展示 MVP

### 漸進式交付

```
Setup + Foundational → 基礎就緒
    ↓
+ User Story 1 → 進站提醒 MVP ✅
    ↓
+ User Story 2 → 趕車倒數 ✅
    ↓
+ User Story 3 → 設定管理 ✅
    ↓
+ WatchOS → Apple Watch 支援 ✅
    ↓
+ Polish → 最終優化 ✅
```

### 平行團隊策略

多人開發時：

1. 團隊共同完成 Setup + Foundational
2. Foundational 完成後：
   - 開發者 A: User Story 1
   - 開發者 B: User Story 2
   - 開發者 C: User Story 3
3. 各故事獨立完成後整合

---

## 備註

- [P] 標記 = 不同檔案、無相依性，可平行執行
- [Story] 標記 = 對應特定使用者故事，便於追蹤
- 每個使用者故事應可獨立完成與測試
- 每完成一個任務或邏輯群組後應 commit
- 可在任何檢查點停下來驗證功能
- 避免：模糊任務、同檔案衝突、破壞獨立性的跨故事相依
