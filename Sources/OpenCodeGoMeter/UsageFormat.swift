import Foundation

enum UsageFormat {
    static func compactDuration(_ interval: TimeInterval) -> String {
        let total = max(0, Int(interval.rounded()))
        let days = total / 86_400
        let hours = (total % 86_400) / 3_600
        let minutes = (total % 3_600) / 60
        let seconds = total % 60

        if days > 0 {
            return "\(days)g \(hours)sa"
        }
        if hours > 0 {
            return "\(hours)sa \(minutes)dk"
        }
        if minutes > 0 {
            return "\(minutes)dk"
        }
        return "\(seconds)sn"
    }
}
