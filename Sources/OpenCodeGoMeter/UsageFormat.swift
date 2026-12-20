import Foundation

enum UsageFormat {
    static func compactDuration(_ interval: TimeInterval, language: AppLanguage) -> String {
        let total = max(0, Int(interval.rounded()))
        let days = total / 86_400
        let hours = (total % 86_400) / 3_600
        let minutes = (total % 3_600) / 60
        let seconds = total % 60

        let dayUnit = language == .turkish ? "g" : "d"
        let hourUnit = language == .turkish ? "sa" : "h"
        let minuteUnit = language == .turkish ? "dk" : "m"
        let secondUnit = language == .turkish ? "sn" : "s"

        if days > 0 {
            return "\(days)\(dayUnit) \(hours)\(hourUnit)"
        }
        if hours > 0 {
            return "\(hours)\(hourUnit) \(minutes)\(minuteUnit)"
        }
        if minutes > 0 {
            return "\(minutes)\(minuteUnit)"
        }
        return "\(seconds)\(secondUnit)"
    }
}
