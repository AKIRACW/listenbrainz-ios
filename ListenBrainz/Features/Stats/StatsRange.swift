import Foundation

/// Time ranges accepted by the ListenBrainz statistics API (`range` query parameter).
enum StatsRange: String, CaseIterable, Identifiable, Sendable {
    case thisWeek = "this_week"
    case thisMonth = "this_month"
    case thisYear = "this_year"
    case week
    case month
    case quarter
    case year
    case halfYearly = "half_yearly"
    case allTime = "all_time"

    var id: String { rawValue }

    var label: LocalizedStringResource {
        switch self {
        case .thisWeek: "This Week"
        case .thisMonth: "This Month"
        case .thisYear: "This Year"
        case .week: "Last Week"
        case .month: "Last Month"
        case .quarter: "Last Quarter"
        case .year: "Last Year"
        case .halfYearly: "Last 6 Months"
        case .allTime: "All Time"
        }
    }
}
