import XCTest
@testable import ListenBrainz

final class StatsRangeTests: XCTestCase {
    func testRawValuesMatchAPIParameters() {
        XCTAssertEqual(StatsRange.thisWeek.rawValue, "this_week")
        XCTAssertEqual(StatsRange.thisMonth.rawValue, "this_month")
        XCTAssertEqual(StatsRange.thisYear.rawValue, "this_year")
        XCTAssertEqual(StatsRange.week.rawValue, "week")
        XCTAssertEqual(StatsRange.month.rawValue, "month")
        XCTAssertEqual(StatsRange.quarter.rawValue, "quarter")
        XCTAssertEqual(StatsRange.year.rawValue, "year")
        XCTAssertEqual(StatsRange.halfYearly.rawValue, "half_yearly")
        XCTAssertEqual(StatsRange.allTime.rawValue, "all_time")
    }

    func testAllCasesHaveLabels() {
        XCTAssertEqual(StatsRange.allCases.count, 9)
        for range in StatsRange.allCases {
            XCTAssertFalse(String(localized: range.label).isEmpty, "Missing label for \(range.rawValue)")
            XCTAssertEqual(range.id, range.rawValue)
        }
    }
}
