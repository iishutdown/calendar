import SwiftUI
import TimetableCore
import TimetableUI

/// A session in a list: times on the left, the course on the right.
struct SessionRow: View {
    let session: Session
    let now: Date
    var showsDate = false

    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button { model.presented = session } label: {
            Group {
                if typeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 6) { times; details }
                } else {
                    HStack(alignment: .top, spacing: 12) {
                        times.frame(width: 58, alignment: .leading)
                        details
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .opacity(session.end <= now ? 0.55 : 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(session.accessibilityText(now: now))
        .accessibilityAddTraits(.isButton)
    }

    private var times: some View {
        VStack(alignment: .leading, spacing: 2) {
            if showsDate {
                Text(ParisTime.dayMonth(session.start)).font(.subheadline.weight(.semibold))
                Text(ParisTime.time(session.start)).font(.subheadline).foregroundStyle(.secondary)
            } else {
                Text(ParisTime.time(session.start)).font(.subheadline.weight(.semibold))
                Text(ParisTime.time(session.end)).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .monospacedDigit()
    }

    private var details: some View {
        HStack(alignment: .top, spacing: 10) {
            CourseBar(session: session)
            VStack(alignment: .leading, spacing: 3) {
                Text(session.courseName).font(.body.weight(.semibold))
                HStack(spacing: 6) {
                    if session.isExam { ExamBadge(color: session.palette.accent) }
                    Text(session.isExam ? session.roomOrPlaceholder : "\(session.kind.label) · \(session.roomOrPlaceholder)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// The course colour. Hatched for exams.
struct CourseBar: View {
    let session: Session

    var body: some View {
        let accent = session.palette.accent
        RoundedRectangle(cornerRadius: 2.5)
            .fill(session.isExam ? session.palette.fill : accent)
            .overlay { if session.isExam { Hatch(spacing: 5).stroke(accent, lineWidth: 2) } }
            .clipShape(.rect(cornerRadius: 2.5))
            .frame(width: 5)
            .frame(minHeight: 36)
            .accessibilityHidden(true)
    }
}

/// A white rounded group on the grouped background.
struct Card<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 24))
    }
}

struct SectionTitle: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.title3.bold())
            .accessibilityAddTraits(.isHeader)
            .padding(.horizontal, 4)
    }
}

/// Shown until the first download has worked.
struct FirstDownloadView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if model.updateFailed && !model.isUpdating {
            ContentUnavailableView {
                Label("Timetable Not Downloaded", systemImage: "wifi.slash")
            } description: {
                Text("Check your internet connection, then try again.")
            } actions: {
                Button("Try Again") { Task { await model.update() } }
                    .buttonStyle(.glassProminent)
            }
        } else {
            ProgressView("Downloading your timetable…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

struct CoursesButton: ToolbarContent {
    @State private var isPresented = false

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button("Courses", systemImage: "line.3.horizontal.decrease") { isPresented = true }
                .sheet(isPresented: $isPresented) { CoursesView() }
        }
    }
}
