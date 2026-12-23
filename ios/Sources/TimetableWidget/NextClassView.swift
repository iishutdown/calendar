import SwiftUI
import TimetableCore
import TimetableUI
import WidgetKit

/// "Now", or when the class is. Counts down by itself in the last hour.
struct WhenLabel: View {
    let session: Session
    let now: Date

    var body: some View {
        if session.isRunning(at: now) {
            Text("Now · until \(ParisTime.time(session.end))")
        } else if session.start.timeIntervalSince(now) <= 3600 {
            Text("Starts in \(Text(timerInterval: now...session.start, countsDown: true, showsHours: false))")
        } else {
            Text("\(ParisTime.relativeDay(session.start, now: now)) at \(ParisTime.time(session.start))")
        }
    }
}

struct NextClassView: View {
    let entry: Entry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let session = entry.timetable.focus(at: entry.date)
        Group {
            switch family {
            case .accessoryInline: inline(session)
            case .accessoryCircular: circular(session)
            case .accessoryRectangular: rectangular(session)
            case .systemMedium: medium(session)
            default: small(session)
            }
        }
        .widgetURL((session.map { DeepLink.session($0.id) } ?? .today).url)
        .containerBackground(for: .widget) {
            if [.systemSmall, .systemMedium].contains(family) {
                LinearGradient.band.overlay {
                    if session?.isExam == true { Hatch(spacing: 14).stroke(.white.opacity(0.07), lineWidth: 5) }
                }
            }
        }
    }

    // MARK: Home Screen

    @ViewBuilder
    private func small(_ session: Session?) -> some View {
        if let session {
            focus(session).foregroundStyle(.white)
        } else {
            nothing.foregroundStyle(.white)
        }
    }

    private func focus(_ session: Session) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            WhenLabel(session: session, now: entry.date)
                .font(.caption.weight(.semibold))
                .monospacedDigit()
                .opacity(0.85)
            Text(session.shortName)
                .font(.title3.bold())
                .lineLimit(3)
                .minimumScaleFactor(0.8)
                .widgetAccentable()
            Spacer(minLength: 0)
            if session.isExam {
                Label("Exam", systemImage: "graduationcap.fill").font(.caption.weight(.semibold))
            }
            Label(session.roomOrPlaceholder, systemImage: "mappin.and.ellipse")
                .font(.footnote.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            if session.isRunning(at: entry.date) {
                ProgressView(timerInterval: session.start...session.end, countsDown: false) {
                } currentValueLabel: {
                }
                .tint(.white)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    @ViewBuilder
    private func medium(_ session: Session?) -> some View {
        if let session {
            let later = entry.timetable.sessions.filter { $0.start >= session.end }.prefix(2)
            HStack(alignment: .top, spacing: 16) {
                focus(session)
                if !later.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Then").font(.caption.weight(.semibold)).opacity(0.85)
                        ForEach(later) { next in
                            VStack(alignment: .leading, spacing: 1) {
                                Text(next.shortName).font(.subheadline.weight(.semibold)).lineLimit(1)
                                Text(detail(next, after: session)).font(.caption).monospacedDigit().lineLimit(1).opacity(0.85)
                            }
                        }
                    }
                    .minimumScaleFactor(0.85)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
            }
            .foregroundStyle(.white)
        } else {
            nothing.foregroundStyle(.white)
        }
    }

    private func detail(_ next: Session, after session: Session) -> String {
        ParisTime.isSameDay(next.start, session.start)
            ? "\(ParisTime.time(next.start)) · \(next.shortRoom)"
            : "\(ParisTime.shortDate(next.start)), \(ParisTime.time(next.start))"
    }

    private var nothing: some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: "checkmark.circle").font(.title2)
            Spacer(minLength: 0)
            Text("No classes scheduled").font(.headline)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: Lock Screen

    @ViewBuilder
    private func inline(_ session: Session?) -> some View {
        if let session {
            Label("\(inlineTime(session)) \(session.shortName), \(session.shortRoom)",
                  systemImage: session.isExam ? "graduationcap.fill" : "book.fill")
        } else {
            Text("No classes scheduled")
        }
    }

    private func inlineTime(_ session: Session) -> String {
        if session.isRunning(at: entry.date) { return "Now" }
        let time = ParisTime.time(session.start)
        return ParisTime.isSameDay(session.start, entry.date) ? time : "\(ParisTime.weekday(session.start)) \(time)"
    }

    @ViewBuilder
    private func circular(_ session: Session?) -> some View {
        if let session, session.isRunning(at: entry.date) {
            ProgressView(timerInterval: session.start...session.end, countsDown: false) {
            } currentValueLabel: {
                Text(session.shortRoom).font(.caption.weight(.semibold)).minimumScaleFactor(0.6).lineLimit(2)
                    .multilineTextAlignment(.center)
            }
            .progressViewStyle(.circular)
            .accessibilityLabel(session.accessibilityText(now: entry.date))
        } else {
            ZStack {
                AccessoryWidgetBackground()
                if let session {
                    let isToday = ParisTime.isSameDay(session.start, entry.date)
                    VStack(spacing: 0) {
                        Text(isToday ? "Next" : ParisTime.weekday(session.start)).font(.caption2)
                        Text(ParisTime.time(session.start)).font(.headline).monospacedDigit().widgetAccentable()
                        Text(isToday ? session.shortRoom : ParisTime.dayMonth(session.start)).font(.caption2)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .padding(4)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(session.accessibilityText(now: entry.date))
                } else {
                    Image(systemName: "checkmark").font(.title2).accessibilityLabel("No classes scheduled")
                }
            }
        }
    }

    @ViewBuilder
    private func rectangular(_ session: Session?) -> some View {
        if let session {
            VStack(alignment: .leading, spacing: 1) {
                WhenLabel(session: session, now: entry.date).font(.caption.weight(.semibold)).monospacedDigit()
                Text(session.shortName).font(.headline).widgetAccentable()
                Text(session.isExam ? "Exam · \(session.roomOrPlaceholder)" : session.roomOrPlaceholder).font(.caption)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            Text("No classes scheduled").font(.headline).frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
