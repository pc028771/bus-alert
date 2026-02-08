# 功能規格書：架構重構 - FastAPI 後端服務

**功能分支**: `002-fastapi-backend`
**建立日期**: 2025-02-08
**狀態**: 草稿
**輸入**: 使用者描述：「我要修改整個技術架構，將 app 的部分做到最單純最簡化，只有顯示與 iCloud 儲存的功能。時間距離計算與 TDX API 整合的功能都改放到 Python FastAPI 服務。」

## 使用者情境與測試 *(必填)*

### 使用者故事 1 - 路線搜尋與到站資訊查詢 (優先順序: P1)

身為一位公車通勤族，我希望在 App 中搜尋公車路線並查看即時到站資訊，這樣我就能知道下一班公車什麼時候到。

**優先順序說明**: 這是所有功能的基礎，沒有路線搜尋與到站資訊就無法使用任何提醒或倒數功能。App 端僅負責顯示，所有資料查詢與計算由後端 API 完成。

**獨立測試方式**: 使用者在 App 中搜尋路線、選擇站牌後，能看到該站牌的即時到站預估時間，即可驗證前後端資料流通完整。

**驗收情境**:

1. **Given** 使用者開啟 App 並選擇城市，**When** 輸入路線關鍵字搜尋，**Then** App 從後端 API 取得符合的路線列表並顯示
2. **Given** 使用者選擇一條路線，**When** 查看路線站牌，**Then** App 從後端 API 取得該路線的站牌清單（含去返程）並顯示
3. **Given** 使用者選擇一個站牌，**When** 查看到站預估，**Then** App 從後端 API 取得即時到站預估時間並顯示
4. **Given** 後端 API 回傳錯誤或逾時，**When** App 接收到錯誤回應，**Then** 顯示友善的錯誤訊息並提供重試選項

---

### 使用者故事 2 - 進站提醒通知 (優先順序: P2)

身為一位在站牌等車的通勤族，我希望在公車即將進站時收到震動、通知或語音播報提醒，這樣我就不會因為滑手機而錯過公車。

**優先順序說明**: 核心提醒功能，依賴 US1 的到站資訊查詢能力。App 負責本機通知排程與發送，後端負責提供到站預估資料。

**獨立測試方式**: 使用者設定一班公車的提醒後，App 定期向後端查詢到站狀態，在公車進站前收到本機通知。

**驗收情境**:

1. **Given** 使用者已設定某路線公車在某站牌的進站提醒（提前 N 站），**When** App 從後端查詢到該公車抵達前 N 站，**Then** 系統依使用者偏好發送震動、通知及/或語音播報
2. **Given** 使用者同時啟用多組提醒設定，**When** 各公車分別抵達設定的提前站數，**Then** 系統分別發送各自的提醒通知
3. **Given** 使用者已設定進站提醒，**When** 後端回報公車狀態變更（誤點、取消），**Then** App 更新提醒並通知使用者
4. **Given** 使用者已設定進站提醒且 App 在背景中，**When** 背景排程觸發向後端查詢，**Then** 系統仍能正常發送本機通知

---

### 使用者故事 3 - 趕車倒數模式 (優先順序: P3)

身為一位正在趕往站牌的通勤族，我希望看到公車到站的倒數計時、我距離站牌的距離與趕路建議，這樣我就知道該走多快才能趕上公車。

**優先順序說明**: 進階功能，需要定位與距離計算。App 透過 MapKit MKDirections 在本機計算實際步行路線距離與預估時間（比直線距離更精確），並根據公車到站時間與步行時間比較產生趕路建議。後端僅提供公車位置與到站預估。

**獨立測試方式**: 使用者啟動倒數模式後，App 從後端取得公車到站預估，同時使用 MKDirections 計算步行距離與時間，綜合產生趕路建議，顯示完整倒數畫面。

**驗收情境**:

1. **Given** 使用者選擇路線與站牌並授權定位，**When** 啟動趕車倒數模式，**Then** App 從後端取得公車位置與預計到站時間，同時使用 MKDirections 計算使用者到站牌的步行距離與時間，顯示完整倒數畫面與趕路建議
2. **Given** 倒數計時進行中，**When** 使用者位置或公車位置更新，**Then** App 重新呼叫 MKDirections 計算步行路線，並與最新到站預估比較，即時更新趕路建議
3. **Given** 倒數計時進行中，**When** App 判定步行時間超過公車到站時間，**Then** 顯示「可能趕不上」並建議查看下一班
4. **Given** 倒數模式啟動，**When** 使用者想結束，**Then** 可一鍵關閉倒數模式

---

### 使用者故事 4 - 提醒設定管理與 iCloud 同步 (優先順序: P4)

身為一位固定通勤的使用者，我希望能儲存常用的提醒設定並透過 iCloud 在裝置間同步，這樣每天通勤就不用重新設定。

**優先順序說明**: 便利性功能，iCloud 同步為 App 端唯一的持久化機制，不依賴後端。

**獨立測試方式**: 使用者建立、編輯、刪除提醒設定，設定透過 iCloud 同步到其他裝置。

**驗收情境**:

1. **Given** 使用者建立一組提醒設定，**When** 選擇「儲存為常用」，**Then** 設定儲存至 iCloud 並出現在常用列表中
2. **Given** 使用者在 iPhone 上修改提醒設定，**When** 開啟 Apple Watch App，**Then** 看到已同步的最新設定
3. **Given** 使用者選擇某常用提醒，**When** 選擇「編輯」或「刪除」，**Then** 變更即時反映在 iCloud 並同步至其他裝置
4. **Given** 使用者有多組常用提醒，**When** 開啟 App，**Then** 可快速啟用任一組已儲存的提醒

---

### 邊界情況

- 當後端 API 無法連線時，App 顯示「無法連線至伺服器」並允許重試，已快取的靜態資料（路線、站牌清單）可離線顯示
- 當後端 API 回傳 HTTP 429（限流）時，App 顯示「查詢過於頻繁，請稍後再試」
- 當後端 API 回傳 HTTP 502/503（TDX 來源異常）時，App 顯示「交通資料來源暫時不可用」
- 當使用者未授權定位時，趕車倒數模式僅顯示公車位置與預計到達時間，不顯示距離與趕路建議
- 當 iCloud 未登入或同步失敗時，提醒設定僅儲存在本機，並提示使用者登入 iCloud 以啟用同步
- 當使用者座標精度不足（如室內定位）時，App 在趕路建議旁標註「定位精度較低，建議僅供參考」
- 當 MKDirections 請求失敗或逾時時，App 退回使用 Haversine 直線距離搭配固定步行速度估算，並標註為「預估值」
- 當多班公車同時觸發提醒時，通知依觸發時間順序發送，語音播報逐一播放不重疊
- 當 App 在背景中且背景重新整理被系統限制時，提醒可能延遲，App 恢復前景後立即更新

## 需求 *(必填)*

### 功能需求

#### App 端（iOS / watchOS）

- **FR-001**: App MUST 透過後端 API 搜尋公車路線，不得直接呼叫 TDX API
- **FR-002**: App MUST 透過後端 API 取得路線站牌清單與即時到站預估
- **FR-003**: App MUST 支援以下本機提醒方式，使用者可自行組合選擇：震動、系統通知、語音播報
- **FR-004**: App MUST 利用 Background App Refresh 定期向後端查詢到站狀態以排程本機通知
- **FR-005**: App MUST 將使用者提醒設定儲存至 iCloud（NSUbiquitousKeyValueStore），支援 iOS 與 watchOS 同步
- **FR-006**: App MUST 在趕車倒數模式中使用 MapKit MKDirections（transportType: .walking）計算使用者到站牌的實際步行距離與預估步行時間
- **FR-006a**: 當 MKDirections 不可用時，App MUST 退回使用 Haversine 直線距離搭配固定步行速度（約 4.5 km/h，含路網修正係數 1.4x）估算
- **FR-007**: App MUST 根據 MKDirections 回傳的步行時間與後端提供的公車到站預估時間，在本機計算趕路建議（可慢走/正常步行/需快走/需跑步/可能趕不上）
- **FR-008**: App MUST 保持趕車倒數模式螢幕常亮直到使用者手動關閉
- **FR-009**: App MUST 在後端 API 錯誤時顯示友善的錯誤訊息與重試選項
- **FR-010**: App MUST 快取靜態資料（路線清單、站牌清單）以減少 API 呼叫次數
- **FR-011**: App MUST NOT 直接呼叫 TDX API，所有 TDX 資料查詢由後端負責；距離/時間計算與趕路建議由 App 本機使用 MapKit 完成
- **FR-011a**: App MUST 使用 identifierForVendor 作為裝置識別符，搭配 App Attest（DCAppAttestService）向後端證明請求來自真實裝置
- **FR-011b**: App MUST 在首次啟動時完成 App Attest 金鑰產生與憑證取得，並將憑證傳送至後端註冊

#### 後端服務（Python FastAPI）

- **FR-012**: 後端 MUST 採用 URL path versioning（`/api/v1/...`），所有 API 端點以版本前綴區分
- **FR-013**: 後端 MUST 提供路線搜尋 API，接受城市與關鍵字參數，回傳符合的路線列表
- **FR-014**: 後端 MUST 提供路線站牌查詢 API，回傳指定路線的站牌清單（含去返程方向、站序與站牌座標）
- **FR-015**: 後端 MUST 提供即時到站預估 API，回傳指定路線在指定站牌的到站預估時間與車輛狀態
- **FR-016**: 後端 MUST 整合 TDX API（含 OAuth 2.0 Client Credentials 認證），App 端不需知道 TDX 細節
- **FR-017**: 後端 MUST 對 TDX 回應資料進行快取，靜態資料（路線、站牌）快取時間 MUST 至少 24 小時，動態資料（到站預估）快取時間 MUST 不超過 30 秒
- **FR-018**: 後端 MUST 回傳統一的錯誤格式，包含錯誤代碼與使用者友善的錯誤訊息
- **FR-019**: 後端 MUST 提供健康檢查端點供監控使用
- **FR-019a**: 後端 MUST 使用 structured JSON logging 輸出至 stdout，由 AWS CloudWatch Logs 收集
- **FR-019b**: 後端 MUST 設定 CloudWatch Metrics/Alarms 監控 API 回應時間、錯誤率與 TDX 來源可用性
- **FR-020**: 後端 MUST 驗證每個 API 請求的 App Attest assertion，拒絕未通過驗證的請求
- **FR-021**: 後端 MUST 支援以 identifierForVendor 為基礎的 per-device rate limiting

### 架構職責劃分

| 功能 | 001 舊架構（純 App） | 002 新架構（App + FastAPI） |
|------|----------------------|---------------------------|
| TDX API 認證 | App 內 TDXAuthService | 後端 FastAPI 服務 |
| TDX API 呼叫 | App 內 TDXService | 後端 FastAPI 服務 |
| 路線/站牌資料快取 | App 內 CacheService | 後端 Redis/記憶體快取 |
| 到站預估查詢 | App 直接呼叫 TDX | App → 後端 API → TDX |
| 距離/步行時間計算 | App 內 DistanceCalculator（Haversine） | App 內 MKDirections（實際路網） |
| 趕路建議 | App 內 RushAdvisor | App 內（不變，改用 MKDirections 時間） |
| 本機通知 | App 內 NotificationService | App 內（不變） |
| 語音播報 | App 內 SpeechService | App 內（不變） |
| iCloud 同步 | App 內 iCloudSyncService | App 內（不變） |
| 定位服務 | App 內 LocationService | App 內（不變，座標用於本機 MKDirections） |
| WatchOS 連動 | WatchConnectivity | WatchConnectivity（不變） |

### 關鍵實體

- **提醒設定 (Reminder)**: 使用者建立的進站提醒，包含：路線 ID、站牌 ID、路線名稱、站牌名稱、提前站數（1-2 站）、提醒方式偏好（震動/通知/語音）、是否為常用設定、啟用狀態。儲存於 iCloud。
- **路線 (Route)**: 公車路線資訊，包含：路線 ID、路線編號、路線名稱、起訖站、城市、路線類型。由後端 API 提供。
- **站牌 (Stop)**: 公車站牌位置，包含：站牌 ID、站牌名稱、地理座標、站序、方向。由後端 API 提供。
- **到站預估 (ArrivalEstimation)**: 公車即時到站預估，包含：預估到站時間、車牌號碼、車輛狀態、更新時間。由後端 API 提供。
- **趕車資訊 (RushInfo)**: App 本機計算結果，包含：使用者與站牌距離（公尺，來自 MKDirections）、預估步行時間（秒，來自 MKDirections）、趕路建議等級（relaxed/normal/hurry/run/unlikely，App 比較步行時間與到站時間後決定）。

## 成功標準 *(必填)*

### 可衡量成果

- **SC-001**: 使用者從開啟 App 到完成設定一組提醒，MUST 在 30 秒內完成
- **SC-002**: 後端 API 平均回應時間 MUST 低於 500ms（不含 TDX 來源延遲）
- **SC-003**: 進站提醒通知 MUST 在公車抵達設定的提前站數時送達（容許誤差：後端資料更新週期 + 背景排程延遲）
- **SC-004**: 後端服務可用率 MUST 達 99.5%
- **SC-005**: App 端不包含任何 TDX API 金鑰或直接呼叫 TDX 的程式碼
- **SC-006**: 靜態資料（路線、站牌）API 在快取命中時回應時間 MUST 低於 50ms

## 目標平台

- **App 端**: iOS 17.0+（iPhone）、watchOS 10.0+（Apple Watch）
- **後端服務**: Python 3.11+、FastAPI、部署於 AWS（ECS 或 Lambda）、ElastiCache（Redis）
- Apple Watch 可獨立顯示趕車倒數與接收進站提醒通知
- 兩平台間提醒設定透過 iCloud 自動同步

## 服務地區範圍

- **市區公車**: 台北市、新北市、桃園市
- **公路客運**: 桃園—台北間公路客運路線
- 資料來源：交通部 TDX 運輸資料流通服務平台（由後端服務整合）

## 資料儲存方式

- **App 端**: iCloud（NSUbiquitousKeyValueStore）儲存使用者提醒設定，本機快取靜態資料
- **後端**: AWS ElastiCache（Redis）快取 TDX 回應資料，不儲存使用者個人資料
- 使用者無需註冊帳號

## 通知機制

- **背景通知**: 本機通知 + Background App Refresh
- App 利用 iOS 背景 App 重新整理機制定期向後端 API 查詢到站狀態
- 根據後端回傳的到站預估時間排程本機通知
- 無需推播伺服器（APNs），所有通知為本機排程
- 注意：背景更新頻率受 iOS 系統排程控制，提醒時間可能有數十秒誤差

## 假設條件

- 後端服務部署於 AWS（ECS 或 Lambda），搭配 ElastiCache（Redis）作為快取層
- TDX API 可透過 OAuth 2.0 Client Credentials 取得存取權杖
- 使用者已登入 iCloud 帳號以啟用跨裝置同步功能
- 使用者裝置支援背景通知功能
- 使用者願意授予必要的系統權限（通知、定位服務）
- 後端服務的 TDX API 金鑰由伺服器端環境變數管理，不暴露給 App 端
- App 使用 identifierForVendor 作為裝置識別符，搭配 App Attest 驗證請求合法性，使用者無需註冊帳號

## 釐清記錄

### Session 2025-02-08

- Q: App↔Backend API 認證方式為何？ → A: 裝置 ID（identifierForVendor）+ App Attest（DCAppAttestService），無需使用者登入，後端驗證每個請求的 attestation 並支援 per-device rate limiting
- Q: 後端部署環境為何？ → A: AWS（ECS 或 Lambda），搭配 ElastiCache（Redis）作為快取層
- Q: 後端 API 版本控制策略為何？ → A: URL path versioning（`/api/v1/...`）
- Q: 後端日誌與監控策略為何？ → A: AWS CloudWatch（structured JSON logging + CloudWatch Metrics/Alarms）
