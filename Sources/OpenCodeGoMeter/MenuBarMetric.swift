import Foundation

enum MenuBarMetric: String, CaseIterable, Identifiable {
    case rolling
    case weekly
    case monthly
    case maximum

    static let defaultMetric: MenuBarMetric = .maximum

    var id: String { rawValue }

    func title(in language: AppLanguage) -> String {
        let l10n = L10n(language: language)
        switch self {
        case .rolling:
            return l10n.metricRolling
        case .weekly:
            return l10n.metricWeekly
        case .monthly:
            return l10n.metricMonthly
        case .maximum:
            return l10n.metricMaximum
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
