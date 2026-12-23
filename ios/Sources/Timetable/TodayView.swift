import SwiftUI
import TimetableCore
import TimetableUI

struct TodayView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationStack {
            TimelineView(.everyMinute) { context in
                if model.hasTimetable {
                    ScrollView { content(now: context.date) }
                        .refreshable { await model.update() }
                } else {
                    FirstDownloadView()
                }
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Today")
            .toolbar { CoursesButton() }
        }
    }

    @ViewBuilder
    private func content(now: Date) -> some View {
        let timetable = model.timetable
        let today = timetable.sessions(on: now)
        let focus = timetable.focus(at: now)
        let exams = timetable.upcomingExams(at: now).prefix(3)

        VStack(alignment: .leading, spacing: 28) {
            VStack(alignment: .leading, spacing: 12) {
                Text(ParisTime.longDate(now))
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)
                if let focus {
                    FocusCard(session: focus, now: now)
                } else {
                    Card {
                        Label("No more classes scheduled", systemImage: "checkmark.circle")
                            .font(.headline)
                    }
                }
            }

            if !today.isEmpty {
                section("Schedule") { DaySchedule(sessions: today, now: now) }
            } else if let day = timetable.focusDay(at: now) {
                section(ParisTime.longDate(day)) {
                    DaySchedule(sessions: timetable.sessions(on: day), now: now)
                }
            }

            if !exams.isEmpty {
                section("Next Exams") {
                    Card {
                        VStack(alignment: .leading, spacing: 14) {
                            ForEach(exams) { exam in
                                if exam.id != exams.first?.id { Divider() }
                                ExamRow(exam: exam, now: now)
                            }
                        }
                    }
                }
            }

            Text(model.updateStatus)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 24)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title)
            content()
        }
    }
}

/// The one loud element in the app: the class that is on, or the next one.
struct FocusCard: View {
    let session: Session
    let now: Date
    @Environment(AppModel.self) private var model

    var body: some View {
        let running = session.isRunning(at: now)
        Button { model.presented = session } label: {
            VStack(alignment: .leading, spacing: 14) {
                Text(running ? "Now" : "Next \(ParisTime.countdown(to: session.start, now: now))")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.85))

                VStack(alignment: .leading, spacing: 4) {
                    Text(session.courseName)
                        .font(.title.bold())
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    if session.isExam {
                        Label("Exam", systemImage: "graduationcap.fill").font(.subheadline.weight(.semibold))
                    }
                }

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 18) { facts(running: running) }
                    VStack(alignment: .leading, spacing: 6) { facts(running: running) }
                }
                .font(.subheadline.weight(.medium))

                if running {
                    VStack(alignment: .leading, spacing: 6) {
                        ProgressView(value: session.progress(at: now)).tint(.white)
                        Text("Ends \(ParisTime.countdown(to: session.end, now: now))")
                            .font(.footnote)
                            .foregroundStyle(.white.opacity(0.85))
                    }
                }
            }
            .foregroundStyle(.white)
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background { FocusBackground(isExam: session.isExam) }
            .clipShape(.rect(cornerRadius: 28))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel((running ? "" : "Next: ") + session.accessibilityText(now: now))
        .accessibilityAddTraits(.isButton)
    }

    @ViewBuilder
    private func facts(running: Bool) -> some View {
        Label(
            running || ParisTime.isSameDay(session.start, now)
                ? session.timeRange : "\(ParisTime.shortDate(session.start)), \(ParisTime.time(session.start))",
            systemImage: "clock"
        )
        .monospacedDigit()
        Label(session.roomOrPlaceholder, systemImage: "mappin.and.ellipse")
    }
}

struct FocusBackground: View {
    let isExam: Bool

    var body: some View {
        LinearGradient.band
            .overlay { if isExam { Hatch(spacing: 14).stroke(.white.opacity(0.07), lineWidth: 5) } }
    }
}

/// A day's sessions in one card, with the breaks between them.
struct DaySchedule: View {
    let sessions: [Session]
    let now: Date

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(Array(sessions.enumerated()), id: \.element.id) { index, session in
                    if index > 0 { gap(from: sessions[index - 1].end, to: session.start) }
                    SessionRow(session: session, now: now)
                }
            }
        }
    }

    @ViewBuilder
    private func gap(from end: Date, to start: Date) -> some View {
        let minutes = Int(start.timeIntervalSince(end) / 60)
        if minutes >= 30 {
            HStack(spacing: 10) {
                VStack { Divider() }
                Text("\(ParisTime.duration(minutes: minutes)) break")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize()
                VStack { Divider() }
            }
        } else {
            Divider()
        }
    }
}
