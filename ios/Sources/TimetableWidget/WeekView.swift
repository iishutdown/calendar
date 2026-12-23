import SwiftUI
import TimetableCore
import TimetableUI
import WidgetKit

/// The week as a small time grid. Moves on to the next week with classes once this one is done.
struct WeekView: View {
    let entry: Entry
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        let now = entry.date
        let monday = ParisTime.monday(of: entry.timetable.focus(at: now)?.start ?? now)
        let days = entry.timetable.weekDays(from: monday)
        let week = days.flatMap { entry.timetable.sessions(on: $0) }
        let hours = entry.timetable.hourRange(for: week)

        VStack(spacing: 4) {
            HStack(spacing: 3) {
                ForEach(days, id: \.self) { header($0) }
            }
            HStack(spacing: 3) {
                ForEach(days, id: \.self) { day in
                    Link(destination: DeepLink.day(day).url) { column(day, hours: hours) }
                }
            }
        }
        .widgetURL(DeepLink.day(monday).url)
        .containerBackground(Color(uiColor: .systemBackground), for: .widget)
    }

    private func header(_ day: Date) -> some View {
        let isToday = ParisTime.isSameDay(day, entry.date)
        return Text("\(ParisTime.weekday(day)) \(ParisTime.dayNumber(day))")
            .font(.caption2.weight(isToday ? .bold : .medium))
            .foregroundStyle(isToday ? Color.bordeaux : .secondary)
            .widgetAccentable(isToday)
            .lineLimit(1)
            .frame(maxWidth: .infinity)
    }

    private func column(_ day: Date, hours: ClosedRange<Int>) -> some View {
        GeometryReader { proxy in
            let perHour = proxy.size.height / CGFloat(hours.count - 1)
            let first = Double(hours.lowerBound)
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 6).fill(.quaternary.opacity(0.5))
                ForEach(Timetable.place(entry.timetable.sessions(on: day))) { placed in
                    let session = placed.session
                    let width = proxy.size.width / CGFloat(placed.laneCount)
                    block(session)
                        .frame(width: max(0, width - 1), height: max(6, CGFloat(session.minutes) / 60 * perHour - 1))
                        .offset(x: CGFloat(placed.lane) * width, y: (ParisTime.hourOfDay(session.start) - first) * perHour)
                }
                let nowHour = ParisTime.hourOfDay(entry.date)
                if ParisTime.isSameDay(day, entry.date), first...Double(hours.upperBound) ~= nowHour {
                    Rectangle().fill(Color.nowLine).frame(height: 2).offset(y: (nowHour - first) * perHour - 1)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "\(ParisTime.longDate(day)): "
                + (entry.timetable.sessions(on: day).map { "\(ParisTime.time($0.start)) \($0.shortName)" }
                    .joined(separator: ", ")))
    }

    private func block(_ session: Session) -> some View {
        let isFullColor = renderingMode == .fullColor
        return VStack(alignment: .leading, spacing: 0) {
            // The medium size is too short for readable names, so it shows the shape of the week.
            if family == .systemLarge {
                Text(session.shortName).font(.caption2.weight(.semibold))
                Text(session.shortRoom).font(.caption2).opacity(0.85)
            }
        }
        .foregroundStyle(isFullColor ? session.palette.text : .primary)
        .padding(3)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background {
            if isFullColor {
                family == .systemLarge ? session.palette.fill : session.palette.accent
            } else {
                Color.primary.opacity(family == .systemLarge ? 0.2 : 0.6)
            }
        }
        .overlay {
            if session.isExam {
                Hatch(spacing: 7).stroke(isFullColor && family == .systemMedium ? Color.white.opacity(0.5) : session.palette.accent.opacity(0.3), lineWidth: 2)
            }
        }
        .clipShape(.rect(cornerRadius: 5))
        .dynamicTypeSize(...DynamicTypeSize.large)
    }
}
