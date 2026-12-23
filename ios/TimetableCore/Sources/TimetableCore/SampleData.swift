import Foundation

/// Made-up classes for the widget gallery, before there is a timetable to show.
public enum SampleData {
    public static func timetable(now: Date) -> Timetable {
        let monday = ParisTime.monday(of: now)
        let today = ParisTime.startOfDay(now)
        func at(_ day: Date, _ hour: Int, _ minute: Int = 0) -> Date {
            ParisTime.calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day)!
        }
        func make(_ id: String, _ key: String, _ name: String, _ kind: Session.Kind,
                  _ start: Date, _ minutes: Double, _ room: String) -> Session {
            Session(id: "sample-\(id)", start: start, end: start.addingTimeInterval(minutes * 60), courseKey: key,
                    courseName: name, kind: kind, room: room, teachers: [], note: "")
        }
        let soon = now.addingTimeInterval(1500)
        var list = [
            make("a", "SMCH", "Solid Mechanics", .lecture, soon, 90, "Salle A1"),
            make("b", "NUMS", "Numerical Methods", .tutorial, soon.addingTimeInterval(6600), 90, "Salle C3"),
            make("exam", "DPST", "Data Processing and Statistics", .exam,
                 at(ParisTime.adding(days: 6, to: today), 9), 180, "Salle R3"),
        ]
        let week: [(Int, Int, Double, String, String)] = [
            (0, 9, 180, "VIBA", "Vibration Analysis"), (0, 14, 90, "LV2", "Spanish"),
            (1, 8, 90, "NUMS", "Numerical Methods"), (1, 13, 180, "IFEA", "Finite Elements"),
            (2, 9, 180, "SMCH", "Solid Mechanics"), (3, 10, 120, "DPST", "Data and Statistics"),
            (3, 14, 180, "PMNG", "Project Management"), (4, 9, 180, "VIBA", "Vibration Analysis"),
        ]
        for (index, item) in week.enumerated() {
            let day = ParisTime.adding(days: item.0, to: monday)
            guard !ParisTime.isSameDay(day, now) else { continue }
            list.append(make("w\(index)", item.3, item.4, .lecture, at(day, item.1), item.2, "Salle A1"))
        }
        return Timetable(all: list)
    }
}
