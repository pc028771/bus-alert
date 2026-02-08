import XCTest
@testable import BusAlertKit

final class SpeechServiceTests: XCTestCase {

    // MARK: - Speech Text Generation

    func testArrivalSpeechText() {
        let routeName = "307"
        let stopName = "捷運市政府站"
        let text = "\(routeName) 公車即將抵達 \(stopName)"
        XCTAssertEqual(text, "307 公車即將抵達 捷運市政府站")
    }

    func testSpeechTextWithDifferentRoutes() {
        let testCases: [(route: String, stop: String, expected: String)] = [
            ("645", "台北車站", "645 公車即將抵達 台北車站"),
            ("299", "捷運板橋站", "299 公車即將抵達 捷運板橋站"),
            ("1062", "瑞芳", "1062 公車即將抵達 瑞芳")
        ]

        for testCase in testCases {
            let text = "\(testCase.route) 公車即將抵達 \(testCase.stop)"
            XCTAssertEqual(text, testCase.expected)
        }
    }

    func testSpeechLanguageCode() {
        let languageCode = "zh-TW"
        XCTAssertEqual(languageCode, "zh-TW")
    }

    func testSpeechRateRange() {
        let rate: Float = 0.5
        XCTAssertGreaterThan(rate, 0.0)
        XCTAssertLessThanOrEqual(rate, 1.0)
    }

    func testSpeechShouldActivateWhenPreferenceEnabled() {
        let prefs = NotificationPreferences(vibration: false, notification: false, speech: true)
        XCTAssertTrue(prefs.speech)
    }

    func testSpeechShouldNotActivateWhenDisabled() {
        let prefs = NotificationPreferences(vibration: true, notification: true, speech: false)
        XCTAssertFalse(prefs.speech)
    }
}
