import Foundation

/// Where a widget opens the app.
public enum DeepLink: Equatable, Sendable {
    case today
    case exams
    case day(Date)
    case session(String)

    private static let scheme = "ensamtimetable"

    public var url: URL {
        var parts = URLComponents()
        parts.scheme = Self.scheme
        switch self {
        case .today: parts.host = "today"
        case .exams: parts.host = "exams"
        case .day(let date):
            parts.host = "day"
            parts.path = "/" + ParisTime.dayKey(date)
        case .session(let id):
            parts.host = "session"
            parts.path = "/" + id
        }
        return parts.url!
    }

    public init?(_ url: URL) {
        guard url.scheme == Self.scheme else { return nil }
        let value = String(url.path.dropFirst())
        switch url.host {
        case "today": self = .today
        case "exams": self = .exams
        case "day":
            guard let day = ParisTime.day(fromKey: value) else { return nil }
            self = .day(day)
        case "session" where !value.isEmpty: self = .session(value)
        default: return nil
        }
    }
}
