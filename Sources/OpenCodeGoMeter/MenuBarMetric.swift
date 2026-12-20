import Foundation

enum MenuBarMetric: String, CaseIterable, Identifiable {
    case rolling
    case weekly
    case monthly
    case maximum

    var id: String { rawValue }

    var title: String {
        switch self {
        case .rolling:
            return "5 saatlik"
        case .weekly:
            return "Haftalık"
        case .monthly:
            return "Aylık"
        case .maximum:
            return "En yüksek"
        }
    }

    func percent(from go: GoUsage) -> Double {
        switch self {
        case .rolling:
            return go.rolling.percent
        case .weekly:
            return go.weekly.percent
        case .monthly:
            return go.monthly.percent
        case .maximum:
            return max(go.rolling.percent, go.weekly.percent, go.monthly.percent)
        }
    }
}
