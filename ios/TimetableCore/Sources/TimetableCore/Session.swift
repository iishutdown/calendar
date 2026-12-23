import Foundation

/// One class or exam in the timetable.
public struct Session: Codable, Hashable, Identifiable, Sendable {
    public enum Kind: String, Codable, Sendable {
        case lecture, tutorial, lab, exam, other

        public var label: String {
            switch self {
            case .lecture: "Lecture"
            case .tutorial: "Tutorial"
            case .lab: "Lab"
            case .exam: "Exam"
            case .other: "Session"
            }
        }
    }

    public var id: String
    public var start: Date
    public var end: Date
    public var courseKey: String
    public var courseName: String
    public var kind: Kind
    /// "Salle A3 INFO", or empty when the timetable has no room.
    public var room: String
    public var teachers: [String]
    public var note: String

    public init(
        id: String, start: Date, end: Date, courseKey: String, courseName: String,
        kind: Kind, room: String, teachers: [String], note: String
    ) {
        self.id = id
        self.start = start
        self.end = end
        self.courseKey = courseKey
        self.courseName = courseName
        self.kind = kind
        self.room = room
        self.teachers = teachers
        self.note = note
    }

    public var isExam: Bool { kind == .exam }
    public var minutes: Int { Int(end.timeIntervalSince(start) / 60) }
    public var timeRange: String { "\(ParisTime.time(start))–\(ParisTime.time(end))" }
    public var shortName: String { Course.shortNames[courseKey] ?? courseName }
    public var roomOrPlaceholder: String { room.isEmpty ? "Room not set" : room }

    /// "A3 INFO", for tight spaces.
    public var shortRoom: String {
        room.hasPrefix("Salle ") ? String(room.dropFirst(6)) : room
    }

    public func isRunning(at now: Date) -> Bool { start <= now && now < end }

    public func progress(at now: Date) -> Double {
        guard end > start else { return 1 }
        return min(1, max(0, now.timeIntervalSince(start) / end.timeIntervalSince(start)))
    }
}

public struct Course: Hashable, Identifiable, Sendable {
    public let id: String
    public let name: String
    public let sessionCount: Int

    /// Clearer names for courses whose timetable names say little.
    static let renames = ["LV2": "Spanish", "FLE1": "French"]

    static let shortNames = [
        "IFEA": "Finite Elements", "SMCH": "Solid Mechanics", "DPST": "Data & Statistics",
        "NUMS": "Numerical Methods", "CAD1": "CAD", "PDMS": "Product Design", "BIBT": "Bibliography",
        "PMNG": "Project Mgmt", "SENG": "Scientific English", "MAT1": "Materials",
        "THSC": "Thermal Science", "VIBA": "Vibrations",
    ]

    /// Courses switched off on the website because they aren't taken.
    public static let hiddenByDefault: Set<String> = ["CAD1", "THSC", "PDMS", "FLE1"]

    private static let hues: [String: Double] = [
        "THSC": 0, "SMCH": 24, "MAT1": 42, "PDMS": 78, "DPST": 140, "IFEA": 172, "CAD1": 200,
        "NUMS": 222, "PMNG": 248, "BIBT": 272, "SENG": 296, "FLE1": 322, "LV2": 345,
    ]

    /// The same hue the website uses for a course, in degrees.
    public static func hue(for key: String) -> Double {
        hues[key] ?? Double(key.unicodeScalars.reduce(7) { ($0 * 31 + Int($1.value)) % 360 })
    }
}
