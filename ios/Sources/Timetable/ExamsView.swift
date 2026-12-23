import SwiftUI
import TimetableCore
import TimetableUI

struct ExamsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationStack {
            TimelineView(.everyMinute) { context in
                let now = context.date
                let exams = model.timetable.upcomingExams(at: now)
                if !model.hasTimetable {
                    FirstDownloadView()
                } else if exams.isEmpty {
                    ContentUnavailableView(
                        "No Exams Scheduled", systemImage: "graduationcap",
                        description: Text("Exams appear here as soon as they are in the timetable."))
                } else {
                    List {
                        ForEach(model.timetable.grouped(exams), id: \.day) { group in
                            Section(ParisTime.longDate(group.day)) {
                                ForEach(group.sessions) { ExamRow(exam: $0, now: now, showsDate: false) }
                            }
                        }
                    }
                    .refreshable { await model.update() }
                }
            }
            .navigationTitle("Exams")
            .toolbar { CoursesButton() }
        }
    }
}

struct ExamRow: View {
    let exam: Session
    let now: Date
    var showsDate = true
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6)) : AnyLayout(HStackLayout(spacing: 12))
        Button { model.presented = exam } label: {
            layout {
                HStack(spacing: 10) {
                    CourseBar(session: exam)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(exam.courseName).font(.body.weight(.semibold))
                        Text(showsDate ? "\(ParisTime.shortDate(exam.start)), \(ParisTime.time(exam.start))"
                             : "\(exam.timeRange) · \(exam.roomOrPlaceholder)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
                Text(exam.isRunning(at: now) ? "now" : ParisTime.countdown(to: exam.start, now: now))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.bordeaux)
                    .monospacedDigit()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            exam.accessibilityText(now: now) + ", " + ParisTime.countdown(to: exam.start, now: now))
        .accessibilityAddTraits(.isButton)
    }
}
