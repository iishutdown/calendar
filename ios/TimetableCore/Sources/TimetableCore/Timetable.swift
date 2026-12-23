import Foundation

/// The sessions to show, sorted by start, and the questions the app and widgets ask about them.
public struct Timetable: Sendable {
    public let all: [Session]
    public let sessions: [Session]

    public init(all: [Session], hiddenCourses: Set<String> = []) {
        self.all = all.sorted { ($0.start, $0.id) < ($1.start, $1.id) }
        sessions = self.all.filter { !hiddenCourses.contains($0.courseKey) }
    }

    public var courses: [Course] {
        Dictionary(grouping: all, by: \.courseKey)
            .map { Course(id: $0.key, name: $0.value[0].courseName, sessionCount: $0.value.count) }
            .sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
    }

    public func sessions(on day: Date) -> [Session] {
        sessions.filter { ParisTime.isSameDay($0.start, day) }
    }

    public func current(at now: Date) -> Session? { sessions.first { $0.isRunning(at: now) } }
    public func next(after now: Date) -> Session? { sessions.first { $0.start > now } }

    /// What matters right now: the class under way, or else the next one.
    public func focus(at now: Date) -> Session? { current(at: now) ?? next(after: now) }

    public func upcomingExams(at now: Date) -> [Session] { sessions.filter { $0.isExam && $0.end > now } }

    /// Today while it still has classes left, otherwise the next day that has any.
    public func focusDay(at now: Date) -> Date? {
        focus(at: now).map { ParisTime.startOfDay($0.start) }
    }

    public func grouped(_ list: [Session]) -> [(day: Date, sessions: [Session])] {
        Dictionary(grouping: list) { ParisTime.startOfDay($0.start) }
            .map { (day: $0.key, sessions: $0.value) }
            .sorted { $0.day < $1.day }
    }

    public func search(_ query: String) -> [Session] {
        let words = Self.fold(query).split(separator: " ")
        guard !words.isEmpty else { return [] }
        return sessions.filter { s in
            let text = Self.fold(
                ([s.courseName, s.shortName, s.room, s.kind.label, s.note] + s.teachers).joined(separator: " "))
            return words.allSatisfy { text.contains($0) }
        }
    }

    private static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: ParisTime.locale)
    }

    /// Monday to Friday, plus weekend days that have a session.
    public func weekDays(from monday: Date) -> [Date] {
        (0..<7).map { ParisTime.adding(days: $0, to: monday) }
            .enumerated()
            .filter { $0.offset < 5 || !sessions(on: $0.element).isEmpty }
            .map(\.element)
    }

    /// The hours a time grid must cover: 8 to 18, stretched for anything outside.
    public func hourRange(for list: [Session]) -> ClosedRange<Int> {
        var low = 8, high = 18
        for s in list {
            low = min(low, Int(ParisTime.hourOfDay(s.start)))
            high = max(high, ParisTime.isSameDay(s.start, s.end) ? Int(ParisTime.hourOfDay(s.end).rounded(.up)) : 24)
        }
        return low...high
    }

    // MARK: Side by side layout

    public struct Placed: Identifiable, Sendable {
        public let session: Session
        public let lane: Int
        public let laneCount: Int
        public var id: String { session.id }
    }

    /// Puts overlapping sessions side by side. Only sessions that overlap share the width.
    public static func place(_ list: [Session]) -> [Placed] {
        var result: [Placed] = []
        var cluster: [(session: Session, lane: Int)] = []
        var laneEnds: [Date] = []

        func flush() {
            result += cluster.map { Placed(session: $0.session, lane: $0.lane, laneCount: laneEnds.count) }
            cluster = []
            laneEnds = []
        }

        for session in list.sorted(by: { ($0.start, $0.id) < ($1.start, $1.id) }) {
            if let last = laneEnds.max(), last <= session.start { flush() }
            if let free = laneEnds.firstIndex(where: { $0 <= session.start }) {
                laneEnds[free] = session.end
                cluster.append((session, free))
            } else {
                laneEnds.append(session.end)
                cluster.append((session, laneEnds.count - 1))
            }
        }
        flush()
        return result
    }

    // MARK: Widgets

    /// Moments within the horizon when what a widget shows changes: a class nears, starts or ends, or a day begins.
    public func changeDates(from now: Date, hours: Int = 48) -> [Date] {
        let limit = now.addingTimeInterval(Double(hours) * 3600)
        var dates: Set<Date> = []
        for s in sessions where s.end > now && s.start < limit {
            dates.formUnion([s.start.addingTimeInterval(-3600), s.start, s.end])
        }
        var midnight = ParisTime.adding(days: 1, to: ParisTime.startOfDay(now))
        while midnight < limit {
            dates.insert(midnight)
            midnight = ParisTime.adding(days: 1, to: midnight)
        }
        return [now] + dates.filter { $0 > now && $0 < limit }.sorted()
    }
}
