import XCTest
@testable import BusAlertKit

final class RushAdvisorTests: XCTestCase {

    // MARK: - Relaxed Advice

    func testRelaxedAdvice() {
        // 100m, 5 min = 0.33 m/s (slow walk)
        let advice = RushAdvisor.calculate(distanceToStop: 100, busArrivalTime: 300)
        XCTAssertEqual(advice, .relaxed)
    }

    func testRelaxedForShortDistance() {
        // 50m, 2 min = 0.42 m/s
        let advice = RushAdvisor.calculate(distanceToStop: 50, busArrivalTime: 120)
        XCTAssertEqual(advice, .relaxed)
    }

    // MARK: - Normal Advice

    func testNormalAdvice() {
        // 200m, 2.5 min = 1.33 m/s (normal walk)
        let advice = RushAdvisor.calculate(distanceToStop: 200, busArrivalTime: 150)
        XCTAssertEqual(advice, .normal)
    }

    // MARK: - Hurry Advice

    func testHurryAdvice() {
        // 210m, 1.5 min = 2.33 m/s (fast walk range: 1.7..<2.5)
        let advice = RushAdvisor.calculate(distanceToStop: 210, busArrivalTime: 90)
        XCTAssertEqual(advice, .hurry)
    }

    // MARK: - Run Advice

    func testRunAdvice() {
        // 300m, 2 min = 2.5 m/s (running speed)
        let advice = RushAdvisor.calculate(distanceToStop: 300, busArrivalTime: 120)
        XCTAssertEqual(advice, .run)
    }

    // MARK: - Unlikely Advice

    func testUnlikelyAdvice() {
        // 500m, 1 min = 8.33 m/s (way too fast)
        let advice = RushAdvisor.calculate(distanceToStop: 500, busArrivalTime: 60)
        XCTAssertEqual(advice, .unlikely)
    }

    func testUnlikelyWhenZeroArrivalTime() {
        let advice = RushAdvisor.calculate(distanceToStop: 100, busArrivalTime: 0)
        XCTAssertEqual(advice, .unlikely)
    }

    func testUnlikelyWhenNegativeArrivalTime() {
        let advice = RushAdvisor.calculate(distanceToStop: 100, busArrivalTime: -30)
        XCTAssertEqual(advice, .unlikely)
    }

    // MARK: - Edge Cases

    func testZeroDistance() {
        let advice = RushAdvisor.calculate(distanceToStop: 0, busArrivalTime: 120)
        XCTAssertEqual(advice, .relaxed)
    }

    func testVeryLargeDistance() {
        // 5km, 5 min = 16.67 m/s
        let advice = RushAdvisor.calculate(distanceToStop: 5000, busArrivalTime: 300)
        XCTAssertEqual(advice, .unlikely)
    }

    // MARK: - Display Text

    func testAdviceDisplayText() {
        XCTAssertEqual(RushAdvisor.Advice.relaxed.displayText, "可慢走")
        XCTAssertEqual(RushAdvisor.Advice.normal.displayText, "正常步行")
        XCTAssertEqual(RushAdvisor.Advice.hurry.displayText, "需快走")
        XCTAssertEqual(RushAdvisor.Advice.run.displayText, "需跑步")
        XCTAssertEqual(RushAdvisor.Advice.unlikely.displayText, "可能趕不上")
    }
}
