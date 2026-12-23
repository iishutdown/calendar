import SwiftUI
import TimetableCore
import TimetableUI
import WidgetKit

@main
struct TimetableWidgets: WidgetBundle {
    var body: some Widget {
        NextClassWidget()
        ScheduleWidget()
        WeekWidget()
        ExamWidget()
    }
}

struct NextClassWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NextClass", provider: Provider()) { NextClassView(entry: $0) }
            .configurationDisplayName("Next Class")
            .description("See which class is on now or next, and where.")
            .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}

struct ScheduleWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Schedule", provider: Provider()) { ScheduleView(entry: $0) }
            .configurationDisplayName("Schedule")
            .description("Keep track of the day’s classes and rooms.")
            .supportedFamilies([.systemMedium, .systemLarge, .accessoryRectangular])
    }
}

struct WeekWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Week", provider: Provider()) { WeekView(entry: $0) }
            .configurationDisplayName("Week")
            .description("See the whole week at its real times.")
            .supportedFamilies([.systemMedium, .systemLarge])
    }
}

struct ExamWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Exams", provider: Provider()) { ExamView(entry: $0) }
            .configurationDisplayName("Exams")
            .description("Count down the days to your next exams.")
            .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}

struct Entry: TimelineEntry {
    let date: Date
    let timetable: Timetable
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry {
        Entry(date: .now, timetable: SampleData.timetable(now: .now))
    }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        let saved = TimetableStore.shared.loadTimetable()
        let isSample = context.isPreview && saved.focus(at: .now) == nil
        completion(isSample ? placeholder(in: context) : Entry(date: .now, timetable: saved))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        Task {
            await TimetableStore.shared.updateIfStale()
            let timetable = TimetableStore.shared.loadTimetable()
            let entries = timetable.changeDates(from: .now).map { Entry(date: $0, timetable: timetable) }
            // With nothing saved the download failed, so try again sooner.
            let wait: TimeInterval = timetable.all.isEmpty ? 15 * 60 : 3 * 3600
            completion(Timeline(entries: entries, policy: .after(.now.addingTimeInterval(wait))))
        }
    }
}
