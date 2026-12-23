import Foundation

/// Classes happen in Paris, so every date is read and shown in Paris time,
/// wherever the phone is.
public enum ParisTime {
    public static let zone = TimeZone(identifier: "Europe/Paris")!
    public static let locale = Locale(identifier: "en_GB")

    public static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        calendar.locale = locale
        calendar.firstWeekday = 2
        calendar.minimumDaysInFirstWeek = 4
        return calendar
    }()

    // MARK: Calendar arithmetic

    public static func startOfDay(_ date: Date) -> Date { calendar.startOfDay(for: date) }

    public static func adding(days: Int, to date: Date) -> Date {
        calendar.date(byAdding: .day, value: days, to: date)!
    }

    public static func monday(of date: Date) -> Date {
        let day = startOfDay(date)
        return adding(days: -((calendar.component(.weekday, from: day) + 5) % 7), to: day)
    }

    public static func firstOfMonth(_ date: Date) -> Date {
        calendar.date(from: calendar.dateComponents([.year, .month], from: date))!
    }

    public static func isSameDay(_ a: Date, _ b: Date) -> Bool { calendar.isDate(a, inSameDayAs: b) }

    /// Whole calendar days from one date to another. Tomorrow is always 1.
    public static func days(from a: Date, to b: Date) -> Int {
        calendar.dateComponents([.day], from: startOfDay(a), to: startOfDay(b)).day ?? 0
    }

    /// Clock hours since midnight. Read from the clock so it stays right on days the clocks change.
    public static func hourOfDay(_ date: Date) -> Double {
        let c = calendar.dateComponents([.hour, .minute], from: date)
        return Double(c.hour ?? 0) + Double(c.minute ?? 0) / 60
    }

    // MARK: Text

    private static func formatter(_ pattern: String) -> DateFormatter {
        let f = DateFormatter()
        f.calendar = calendar
        f.locale = locale
        f.timeZone = zone
        f.dateFormat = pattern
        return f
    }

    private static let timeFormat = formatter("HH:mm")
    private static let dayNumberFormat = formatter("d")
    private static let weekdayFormat = formatter("EEE")
    private static let weekdayLongFormat = formatter("EEEE")
    private static let shortFormat = formatter("EEE d MMM")
    private static let dayMonthFormat = formatter("d MMM")
    private static let longFormat = formatter("EEEE d MMMM")
    private static let monthFormat = formatter("MMMM yyyy")
    private static let keyFormat = formatter("yyyy-MM-dd")

    /// "09:00"
    public static func time(_ date: Date) -> String { timeFormat.string(from: date) }
    /// "5"
    public static func dayNumber(_ date: Date) -> String { dayNumberFormat.string(from: date) }
    /// "Tue"
    public static func weekday(_ date: Date) -> String { weekdayFormat.string(from: date) }
    /// "Tuesday"
    public static func weekdayLong(_ date: Date) -> String { weekdayLongFormat.string(from: date) }
    /// "Tue 5 Jan"
    public static func shortDate(_ date: Date) -> String { shortFormat.string(from: date) }
    /// "5 Jan"
    public static func dayMonth(_ date: Date) -> String { dayMonthFormat.string(from: date) }
    /// "Tuesday 5 January"
    public static func longDate(_ date: Date) -> String { longFormat.string(from: date) }
    /// "January 2027"
    public static func month(_ date: Date) -> String { monthFormat.string(from: date) }

    /// "2027-01-05", used in links from widgets.
    public static func dayKey(_ date: Date) -> String { keyFormat.string(from: date) }
    public static func day(fromKey key: String) -> Date? { keyFormat.date(from: key) }

    /// "Today", "Tomorrow", or "Tue 5 Jan".
    public static func relativeDay(_ date: Date, now: Date) -> String {
        switch days(from: now, to: date) {
        case 0: "Today"
        case 1: "Tomorrow"
        default: shortDate(date)
        }
    }

    /// "in 25 min", "in 2 h 10 min", "tomorrow", "in 13 days".
    public static func countdown(to date: Date, now: Date) -> String {
        let days = days(from: now, to: date)
        if days == 1 { return "tomorrow" }
        if days > 1 { return "in \(days) days" }
        // Round up, so a class 30 seconds away is "in 1 min" and not "in 0 min".
        let minutes = Int((date.timeIntervalSince(now) / 60).rounded(.up))
        return minutes <= 0 ? "now" : "in \(duration(minutes: minutes))"
    }

    /// "3 h", "1 h 30 min", "45 min".
    public static func duration(minutes: Int) -> String {
        let hours = minutes / 60, rest = minutes % 60
        if hours == 0 { return "\(rest) min" }
        return rest == 0 ? "\(hours) h" : "\(hours) h \(rest) min"
    }
}
