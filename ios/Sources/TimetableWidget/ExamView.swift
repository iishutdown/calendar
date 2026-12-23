import SwiftUI
import TimetableCore
import TimetableUI
import WidgetKit

struct ExamView: View {
    let entry: Entry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let exams = entry.timetable.upcomingExams(at: entry.date)
        Group {
            if let exam = exams.first {
                switch family {
                case .accessoryInline:
                    Label("\(exam.shortName) \(countdown(exam))", systemImage: "graduationcap.fill")
                case .accessoryCircular: circular(exam)
                case .accessoryRectangular: rectangular(exam)
                case .systemMedium: medium(exams)
                default: small(exam)
                }
            } else {
                none
            }
        }
        .widgetURL(DeepLink.exams.url)
        .containerBackground(Color(uiColor: .systemBackground), for: .widget)
    }

    private func countdown(_ exam: Session) -> String {
        if exam.isRunning(at: entry.date) { return "now" }
        // Hours would go stale between updates, so the day itself shows the start time.
        return ParisTime.isSameDay(exam.start, entry.date)
            ? "at \(ParisTime.time(exam.start))" : ParisTime.countdown(to: exam.start, now: entry.date)
    }

    private func small(_ exam: Session) -> some View {
        let days = ParisTime.days(from: entry.date, to: exam.start)
        return VStack(alignment: .leading, spacing: 2) {
            Label("Exam", systemImage: "graduationcap.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.bordeaux)
                .widgetAccentable()
            Text(exam.shortName).font(.headline).lineLimit(2).minimumScaleFactor(0.85)
            Spacer(minLength: 0)
            if days > 0 {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text("\(days)").font(.system(.largeTitle, design: .rounded, weight: .bold)).monospacedDigit()
                    Text(days == 1 ? "day" : "days").font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
                }
            } else {
                Text(exam.isRunning(at: entry.date) ? "Now" : "Today").font(.title.bold())
            }
            Text("\(ParisTime.shortDate(exam.start)), \(ParisTime.time(exam.start))")
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func medium(_ exams: [Session]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Next exams", systemImage: "graduationcap.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.bordeaux)
                .widgetAccentable()
            ForEach(exams.prefix(3)) { exam in
                Link(destination: DeepLink.session(exam.id).url) {
                    HStack(spacing: 8) {
                        Text(ParisTime.dayMonth(exam.start))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                            .frame(width: 56, alignment: .leading)
                        Text(exam.shortName).font(.subheadline.weight(.semibold))
                        Spacer(minLength: 0)
                        Text(countdown(exam)).font(.subheadline).monospacedDigit()
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                }
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func circular(_ exam: Session) -> some View {
        let days = ParisTime.days(from: entry.date, to: exam.start)
        return ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: -1) {
                Image(systemName: "graduationcap.fill").font(.caption2)
                Text(days > 0 ? "\(days)" : ParisTime.time(exam.start))
                    .font(days > 0 ? .title2.bold() : .subheadline.bold())
                    .monospacedDigit()
                    .widgetAccentable()
                Text(days == 0 ? "today" : days == 1 ? "day" : "days").font(.caption2)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(exam.shortName) exam \(countdown(exam))")
    }

    private func rectangular(_ exam: Session) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Label("Exam \(countdown(exam))", systemImage: "graduationcap.fill").font(.caption.weight(.semibold))
            Text(exam.shortName).font(.headline).widgetAccentable()
            Text("\(ParisTime.shortDate(exam.start)), \(ParisTime.time(exam.start))").font(.caption).monospacedDigit()
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var none: some View {
        switch family {
        case .accessoryInline: Text("No exams scheduled")
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                Image(systemName: "checkmark").font(.title2)
            }
            .accessibilityLabel("No exams scheduled")
        default:
            Text("No exams scheduled")
                .font(.headline)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}
