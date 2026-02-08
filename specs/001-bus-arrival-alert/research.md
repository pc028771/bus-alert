# 技術研究報告：公車進站提醒

**功能分支**: `001-bus-arrival-alert`
**日期**: 2025-02-07

## 研究項目總覽

| 項目 | 狀態 | 決策 |
|------|------|------|
| TDX API 整合 | ✅ 完成 | 使用 TDX PTX API v2/v3 |
| iCloud 同步方案 | ✅ 完成 | 使用 NSUbiquitousKeyValueStore |
| 背景更新機制 | ✅ 完成 | Background App Refresh + BGTaskScheduler |
| 語音播報方案 | ✅ 完成 | AVSpeechSynthesizer |
| WatchOS 通訊 | ✅ 完成 | WatchConnectivity |

---

## 1. TDX API 整合

### 決策
使用交通部 TDX (Transport Data eXchange) 運輸資料流通服務平台的公車動態 API。

### 理由
- 政府官方資料來源，資料品質有保障
- 涵蓋全台公車動態資訊，包含雙北、桃園
- 提供 RESTful API，支援 JSON 格式
- 免費額度足夠小型應用使用（每日 50,000 次）

### 考慮的替代方案
| 方案 | 優點 | 缺點 | 結論 |
|------|------|------|------|
| TDX API | 官方、完整、免費額度 | 需申請 API Key | ✅ 採用 |
| 各縣市獨立 API | 可能更即時 | 格式不統一、維護成本高 | ❌ 捨棄 |
| 爬蟲擷取 | 無需 API Key | 不穩定、法律風險 | ❌ 捨棄 |

### 關鍵 API 端點

```
# 公車路線資料
GET /v2/Bus/Route/City/{City}
GET /v2/Bus/Route/InterCity

# 站牌資料
GET /v2/Bus/Stop/City/{City}

# 即時到站預估
GET /v2/Bus/EstimatedTimeOfArrival/City/{City}
GET /v2/Bus/EstimatedTimeOfArrival/InterCity

# 即時車輛位置
GET /v2/Bus/RealTimeNearStop/City/{City}
```

### 資料更新頻率
- 即時到站預估：約 30-60 秒更新一次
- 車輛位置：約 20-30 秒更新一次

### API 認證
- 需申請 TDX 會員取得 Client ID 與 Client Secret
- 使用 OAuth 2.0 Client Credentials 取得 Access Token
- Token 有效期限 24 小時

---

## 2. iCloud 同步方案

### 決策
使用 NSUbiquitousKeyValueStore 進行輕量級 iCloud 同步。

### 理由
- 設定資料量小（提醒設定約數 KB）
- 實作簡單，無需額外後端
- 自動處理同步衝突（Last Write Wins）
- iOS 與 WatchOS 原生支援

### 考慮的替代方案
| 方案 | 優點 | 缺點 | 結論 |
|------|------|------|------|
| NSUbiquitousKeyValueStore | 簡單、輕量 | 容量限制 1MB | ✅ 採用 |
| CloudKit | 功能完整、容量大 | 實作複雜 | ❌ 過度設計 |
| 自建後端 + 帳號 | 完全控制 | 增加維運成本 | ❌ 不符需求 |

### 實作要點
```swift
// 儲存
let store = NSUbiquitousKeyValueStore.default
store.set(encodedReminders, forKey: "reminders")
store.synchronize()

// 讀取與監聽變更
NotificationCenter.default.addObserver(
    forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
    object: store,
    queue: .main
) { notification in
    // 處理同步更新
}
```

### 限制
- 總容量限制：1 MB
- 單一鍵值限制：1 MB
- 同步延遲：通常數秒內，最長可能數分鐘

---

## 3. 背景更新機制

### 決策
結合 Background App Refresh 與 BGTaskScheduler 實現背景資料更新。

### 理由
- iOS 原生支援，無需推播伺服器
- 可在背景定期拉取公車動態
- 搭配本機通知實現提醒功能

### 考慮的替代方案
| 方案 | 優點 | 缺點 | 結論 |
|------|------|------|------|
| Background App Refresh | 無需後端 | 執行時間不確定 | ✅ 採用 |
| Silent Push Notification | 可精確控制時間 | 需要後端伺服器 | ❌ 不符架構 |
| 前景輪詢 | 可靠 | 耗電、需保持 App 開啟 | ❌ 體驗差 |

### 實作要點

```swift
// 註冊背景任務
func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
    BGTaskScheduler.shared.register(
        forTaskWithIdentifier: "com.busalert.refresh",
        using: nil
    ) { task in
        self.handleAppRefresh(task: task as! BGAppRefreshTask)
    }
    return true
}

// 排程背景任務
func scheduleAppRefresh() {
    let request = BGAppRefreshTaskRequest(identifier: "com.busalert.refresh")
    request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60) // 最早 15 分鐘後
    try? BGTaskScheduler.shared.submit(request)
}
```

### 限制與注意事項
- 背景執行時間約 30 秒
- 執行時機由 iOS 系統決定（考慮電量、網路、使用習慣）
- 啟用中的提醒應優先處理
- 需在 Info.plist 設定 `BGTaskSchedulerPermittedIdentifiers`

---

## 4. 語音播報方案

### 決策
使用 AVSpeechSynthesizer 進行中文語音播報。

### 理由
- iOS 內建，無需額外 SDK
- 支援中文（zh-TW）語音
- 可在背景播放（需設定 Audio Session）
- 無網路需求，離線可用

### 考慮的替代方案
| 方案 | 優點 | 缺點 | 結論 |
|------|------|------|------|
| AVSpeechSynthesizer | 內建、離線可用 | 語音較機械 | ✅ 採用 |
| Google Cloud TTS | 語音自然 | 需網路、付費 | ❌ 複雜度過高 |
| 預錄音檔 | 品質可控 | 難以動態組合 | ❌ 不實際 |

### 實作要點

```swift
import AVFoundation

class SpeechService {
    private let synthesizer = AVSpeechSynthesizer()

    func speak(_ text: String) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "zh-TW")
        utterance.rate = 0.5 // 語速
        utterance.pitchMultiplier = 1.0

        synthesizer.speak(utterance)
    }
}

// 背景播放設定
func setupAudioSession() {
    let session = AVAudioSession.sharedInstance()
    try? session.setCategory(.playback, mode: .default, options: [.duckOthers])
    try? session.setActive(true)
}
```

### 語音播報範例
- 「307 公車即將抵達捷運市政府站」
- 「645 公車即將抵達台北車站」

---

## 5. WatchOS 通訊

### 決策
使用 WatchConnectivity 框架實現 iOS 與 WatchOS 間的資料同步與通訊。

### 理由
- Apple 官方推薦方案
- 支援背景傳輸
- 可傳送即時訊息與 Context 資料

### 通訊模式選擇

| 模式 | 用途 | 採用 |
|------|------|------|
| Application Context | 同步最新狀態（提醒設定） | ✅ |
| User Info Transfer | 佇列式傳送（歷史記錄） | ⚠️ 備用 |
| Message | 即時通訊（手動觸發同步） | ✅ |
| File Transfer | 大檔案傳送 | ❌ 不需要 |

### 實作要點

```swift
import WatchConnectivity

class WatchConnectivityService: NSObject, WCSessionDelegate {
    static let shared = WatchConnectivityService()

    func activate() {
        if WCSession.isSupported() {
            let session = WCSession.default
            session.delegate = self
            session.activate()
        }
    }

    // 同步提醒設定到 Watch
    func syncReminders(_ reminders: [Reminder]) {
        guard WCSession.default.activationState == .activated else { return }

        let context = ["reminders": encodedReminders]
        try? WCSession.default.updateApplicationContext(context)
    }

    // 接收來自 Watch 的更新
    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String : Any]) {
        // 處理 Watch 端的設定變更
    }
}
```

### 注意事項
- WatchOS App 可獨立運作（無需 iPhone 在旁）
- 透過 iCloud 作為最終一致性來源
- 離線時優先使用本機快取

---

## 6. 趕路建議演算法

### 決策
基於距離與時間比較，提供四級趕路建議。

### 演算法

```swift
struct RushAdvisor {
    // 步行速度參數 (m/s)
    static let walkingSpeed: Double = 1.2      // 4.3 km/h
    static let fastWalkingSpeed: Double = 1.7  // 6.1 km/h
    static let runningSpeed: Double = 2.5      // 9.0 km/h

    enum Advice {
        case relaxed      // 可慢走
        case normal       // 正常步行
        case hurry        // 需快走
        case run          // 需跑步
        case unlikely     // 可能趕不上
    }

    static func calculate(
        distanceToStop: Double,    // 公尺
        busArrivalTime: TimeInterval // 秒
    ) -> Advice {
        guard busArrivalTime > 0 else { return .unlikely }

        let requiredSpeed = distanceToStop / busArrivalTime

        switch requiredSpeed {
        case ..<walkingSpeed:
            return .relaxed
        case walkingSpeed..<fastWalkingSpeed:
            return .normal
        case fastWalkingSpeed..<runningSpeed:
            return .hurry
        case runningSpeed..<(runningSpeed * 1.3):
            return .run
        default:
            return .unlikely
        }
    }
}
```

### 建議文字對照
| Advice | 顯示文字 | 顏色 |
|--------|---------|------|
| relaxed | 可慢走 | 綠色 |
| normal | 正常步行 | 綠色 |
| hurry | 需快走 | 橘色 |
| run | 需跑步 | 紅色 |
| unlikely | 可能趕不上 | 灰色 |

---

## 結論

所有技術研究項目已完成，無 NEEDS CLARIFICATION 項目。技術方案確認如下：

1. **資料來源**: TDX API（需申請 API Key）
2. **資料同步**: NSUbiquitousKeyValueStore (iCloud)
3. **背景更新**: BGTaskScheduler + Background App Refresh
4. **語音播報**: AVSpeechSynthesizer (zh-TW)
5. **Watch 通訊**: WatchConnectivity (Application Context)
6. **趕路建議**: 距離/時間比較演算法

可進入 Phase 1 設計階段。
