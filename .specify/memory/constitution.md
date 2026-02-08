<!--
Sync Impact Report
==================
Version change: 1.0.0 → 1.1.0

Modified principles:
- IV. 效能要求: Split API response time into direct (<200ms) and proxy/gateway (<500ms, cache hit <50ms) tiers; replaced web-only UI metrics with platform-aware section (Web + Mobile); generalized "database queries" to "data store operations"

Added sections: N/A
Removed sections: N/A

Templates requiring updates:
- .specify/templates/plan-template.md ✅ (compatible - Constitution Check section exists)
- .specify/templates/spec-template.md ✅ (compatible - requirements structure supports principles)
- .specify/templates/tasks-template.md ✅ (compatible - test-first workflow supported)

Follow-up TODOs: None
-->

# Bus Alert 專案章程 (Constitution)

## 核心原則 (Core Principles)

### I. 程式碼品質 (Code Quality)

本專案所有程式碼 MUST 遵循以下品質標準：

- **可讀性優先**：程式碼 MUST 具備清晰的命名、適當的結構與必要的註解。程式碼是寫給人讀的，機器執行只是附帶效果。
- **單一職責原則**：每個模組、類別、函數 MUST 只負責一項明確的任務。若無法用一句話描述其職責，則需要重構。
- **DRY 原則 (Don't Repeat Yourself)**：相同邏輯 MUST NOT 重複出現超過兩次。發現重複時，MUST 抽取為共用函數或模組。
- **程式碼審查**：所有程式碼變更 MUST 經過 code review。審查者 MUST 檢查：功能正確性、程式碼風格一致性、潛在效能問題、安全性考量。
- **靜態分析**：專案 MUST 配置並通過 linting 工具檢查。所有警告 MUST 被處理或明確標註忽略原因。

**理由**：高品質程式碼減少維護成本、降低 bug 發生率、提升團隊協作效率。

### II. 測試標準 (Testing Standards)

本專案採用 Test-First 開發方法，測試 MUST 遵循以下規範：

- **測試先行 (Test-First)**：實作功能前 MUST 先撰寫測試案例。測試 MUST 先失敗 (Red)，再實作使其通過 (Green)，最後重構 (Refactor)。
- **測試覆蓋率**：核心業務邏輯 MUST 達到 80% 以上測試覆蓋率。關鍵路徑 MUST 達到 100% 覆蓋。
- **測試分層**：
  - **單元測試 (Unit Tests)**：獨立測試單一函數/方法，MUST 快速執行且無外部依賴
  - **整合測試 (Integration Tests)**：測試模組間互動，包含資料庫、API 等外部系統
  - **契約測試 (Contract Tests)**：驗證 API 介面符合約定規格
- **測試品質**：每個測試 MUST 遵循 AAA 模式 (Arrange-Act-Assert)。測試案例名稱 MUST 清楚描述測試情境與預期結果。
- **持續整合**：所有測試 MUST 在 CI 環境中自動執行。測試失敗 MUST 阻擋程式碼合併。

**理由**：完善的測試是軟體品質的基石，Test-First 確保功能符合需求且具備可驗證性。

### III. 使用者體驗一致性 (User Experience Consistency)

所有使用者介面與互動 MUST 遵循一致性原則：

- **視覺一致性**：相同類型的 UI 元件 MUST 具備一致的外觀、間距、色彩與字型。MUST 建立並遵循設計系統 (Design System)。
- **互動一致性**：相同操作 MUST 產生可預期的結果。按鈕、表單、導航等互動模式 MUST 全專案統一。
- **回饋一致性**：系統狀態變化 MUST 即時回饋給使用者。載入中、成功、錯誤等狀態 MUST 有明確且一致的視覺/文字提示。
- **錯誤處理**：錯誤訊息 MUST 以使用者可理解的語言呈現。MUST 提供明確的解決建議或下一步行動指引。
- **無障礙設計 (Accessibility)**：介面 MUST 符合 WCAG 2.1 AA 標準。支援鍵盤導航、螢幕閱讀器等輔助工具。

**理由**：一致的使用者體驗降低學習成本、建立使用者信任、提升產品專業度。

### IV. 效能要求 (Performance Requirements)

本專案 MUST 達成以下效能標準：

- **回應時間**：
  - 直接 API（無外部服務依賴）回應時間 p95 MUST < 200ms
  - 代理/閘道 API（含外部服務呼叫，如 TDX）回應時間 p95 MUST < 500ms；快取命中 MUST < 50ms
  - 使用者互動至回饋時間 MUST < 100ms
- **UI 效能**（依平台適用）：
  - Web：頁面首次內容繪製 (FCP) MUST < 1.5 秒；核心功能 bundle < 200KB (gzipped)
  - Mobile (iOS/watchOS)：App 啟動至可互動 MUST < 2 秒；UI 執行緒 MUST 維持 60fps（無掉幀）
- **資源使用**：
  - 記憶體使用 MUST 保持穩定，無記憶體洩漏
- **可擴展性**：
  - 系統 MUST 能處理預期負載的 2 倍流量
  - 資料存取操作 MUST 使用適當的索引或鍵值設計，避免全量掃描
- **效能監控**：
  - 關鍵路徑 MUST 有效能指標監控
  - 效能退化 MUST 觸發警報
- **效能測試**：重大功能變更前 MUST 執行效能基準測試，確保無明顯退化。

**理由**：良好的效能直接影響使用者體驗與系統可靠性，效能問題往往在後期修復成本極高。

## 語言與文件規範 (Language & Documentation Standards)

本專案所有規格文件與計畫文件 MUST 以繁體中文 (zh-TW) 撰寫：

- **適用範圍**：
  - 功能規格書 (spec.md)
  - 實作計畫 (plan.md)
  - 任務清單 (tasks.md)
  - 設計文件與架構說明
  - 使用者故事與驗收條件
- **例外情況**：
  - 程式碼註解：SHOULD 使用英文以維持程式碼國際化
  - 技術術語：MAY 保留英文原文並附加中文說明
  - commit message：SHOULD 使用英文以符合業界慣例
- **格式要求**：
  - 文件 MUST 使用 Markdown 格式
  - 標題層級 MUST 符合 CommonMark 規範
  - 專有名詞首次出現時 SHOULD 附加英文原文

**理由**：使用團隊熟悉的語言撰寫文件，降低溝通成本，確保規格被正確理解與執行。

## 開發工作流程 (Development Workflow)

所有功能開發 MUST 遵循以下工作流程：

1. **規格撰寫**：使用 `/speckit.specify` 建立功能規格
2. **規格釐清**：使用 `/speckit.clarify` 確認所有細節
3. **實作計畫**：使用 `/speckit.plan` 產生技術設計
4. **任務拆解**：使用 `/speckit.tasks` 建立可執行任務
5. **品質檢查**：使用 `/speckit.analyze` 驗證一致性
6. **實作執行**：使用 `/speckit.implement` 逐步完成任務

每個階段完成後 MUST 進行審查，確保符合本章程原則。

## Governance

本章程為 Bus Alert 專案的最高指導原則：

- **優先順序**：本章程 MUST 優先於其他開發慣例與文件。當衝突發生時，以本章程為準。
- **合規驗證**：所有 Pull Request MUST 由審查者確認符合本章程原則。CI/CD 流程 MUST 包含章程合規檢查點。
- **修訂程序**：
  1. 提出修訂提案並說明理由
  2. 團隊討論並達成共識
  3. 更新章程內容
  4. 制定遷移計畫（若有破壞性變更）
  5. 更新版本號
- **版本規範**：採用語意化版本 (MAJOR.MINOR.PATCH)
  - MAJOR：移除原則或不相容的治理變更
  - MINOR：新增原則或重大擴充
  - PATCH：文字修正、澄清說明

**Version**: 1.1.0 | **Ratified**: 2025-02-07 | **Last Amended**: 2026-02-08
