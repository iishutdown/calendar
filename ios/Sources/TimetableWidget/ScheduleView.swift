import SwiftUI
import TimetableCore
import TimetableUI
import WidgetKit

/// The rest of today, or the next day that has classes.
struct ScheduleView: View {
    let entry: Entry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let now = entry.date
        let day = entry.timetable.focusDay(at: now)
        let left = day.map { entry.timetable.sessions(on: $0).filter { $0.end > now } } ?? []

        Group {
            if let day, !left.isEmpty {
                if family == .accessoryRectangular {
                    lockScreen(day: day, sessions: left)
                } else {
                    homeScreen(day: day, sessions: left)
                }
            } else {
                Text("No classes scheduled")
                    .font(.headline)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
        .widgetURL((day.map(DeepLink.day) ?? .today).url)
        .containerBackground(Color(uiColor: .systemBackground), for: .widget)
    }

    private func lockScreen(day: Date, sessions: [Session]) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            // The day only needs saying when it isn't today, which leaves room for a third class.
            if !ParisTime.isSameDay(day, entry.date) {
                Text(ParisTime.relativeDay(day, now: entry.date)).font(.caption.weight(.semibold)).widgetAccentable()
            }
            ForEach(sessions.prefix(ParisTime.isSameDay(day, entry.date) ? 3 : 2)) { session in
                Text("\(Text(ParisTime.time(session.start)).fontWeight(.semibold)) \(session.shortName)")
                    .font(.caption)
                    .monospacedDigit()
                    .accessibilityLabel(session.accessibilityText(now: entry.date))
            }
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private func homeScreen(day: Date, sessions: [Session]) -> some View {
        let isLarge = family == .systemLarge
        let limit = isLarge ? 4 : 2
        // The large size also says what comes on the following class day.
        let following = isLarge && sessions.count <= 2
            ? entry.timetable.focusDay(at: ParisTime.adding(days: 1, to: day)) : nil

        return VStack(alignment: .leading, spacing: isLarge ? 10 : 8) {
            header(day, extra: sessions.count - limit)
            ForEach(sessions.prefix(limit)) { row($0) }
            if let following {
                header(following, extra: 0).padding(.top, 6)
                ForEach(entry.timetable.sessions(on: following).prefix(2)) { row($0) }
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func header(_ day: Date, extra: Int) -> some View {
        HStack {
            Text(ParisTime.relativeDay(day, now: entry.date))
                .font(.subheadline.bold())
                .foregroundStyle(Color.bordeaux)
                .widgetAccentable()
            Spacer()
            if extra > 0 { Text("\(extra) more").font(.caption).foregroundStyle(.secondary) }
        }
    }

    private func row(_ session: Session) -> some View {
        Link(destination: DeepLink.session(session.id).url) {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 2).fill(session.palette.accent).frame(width: 4).widgetAccentable()
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 6) {
                        Text(session.shortName).font(.subheadline.weight(.semibold))
                        if session.isExam { Image(systemName: "graduationcap.fill").font(.caption) }
                    }
                    Text("\(session.timeRange) · \(session.roomOrPlaceholder)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                .lineLimit(1)
                Spacer(minLength: 0)
                if session.isRunning(at: entry.date) {
                    Text("Now").font(.caption.bold()).foregroundStyle(Color.nowLine)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(session.accessibilityText(now: entry.date))
    }
}
