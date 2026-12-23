import SwiftUI
import TimetableCore
import TimetableUI

struct SearchView: View {
    @Environment(AppModel.self) private var model
    @State private var query = ""

    var body: some View {
        NavigationStack {
            let results = model.timetable.search(query)
            List {
                if query.trimmingCharacters(in: .whitespaces).isEmpty {
                    Section("Courses") {
                        ForEach(model.timetable.courses.filter { !model.hiddenCourses.contains($0.id) }) { course in
                            NavigationLink(value: course.id) { CourseLabel(course: course) }
                        }
                    }
                } else {
                    let now = Date.now
                    let upcoming = results.filter { $0.end > now }
                    let past = results.filter { $0.end <= now }
                    if !upcoming.isEmpty {
                        Section("Upcoming") { rows(upcoming, now: now) }
                    }
                    if !past.isEmpty {
                        Section("Past") { rows(past.reversed(), now: now) }
                    }
                }
            }
            .overlay {
                if results.isEmpty, !query.trimmingCharacters(in: .whitespaces).isEmpty {
                    ContentUnavailableView.search(text: query)
                }
            }
            .navigationTitle("Search")
            .navigationDestination(for: String.self) { CourseSessionsView(courseKey: $0) }
            .searchable(text: $query, prompt: "Course, room or teacher")
        }
    }

    private func rows(_ sessions: [Session], now: Date) -> some View {
        ForEach(sessions) { SessionRow(session: $0, now: now, showsDate: true) }
    }
}

struct CourseLabel: View {
    let course: Course

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(course.name)
                Text("\(course.sessionCount) session\(course.sessionCount == 1 ? "" : "s")")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: "circle.fill")
                .font(.footnote)
                .foregroundStyle(CoursePalette(course.id).accent)
        }
    }
}

struct CourseSessionsView: View {
    let courseKey: String
    @Environment(AppModel.self) private var model

    var body: some View {
        let now = Date.now
        let sessions = model.timetable.sessions.filter { $0.courseKey == courseKey }
        let upcoming = sessions.filter { $0.end > now }
        let past = sessions.filter { $0.end <= now }
        List {
            if !upcoming.isEmpty {
                Section("Upcoming") { ForEach(upcoming) { SessionRow(session: $0, now: now, showsDate: true) } }
            }
            if !past.isEmpty {
                Section("Past") { ForEach(past.reversed()) { SessionRow(session: $0, now: now, showsDate: true) } }
            }
        }
        .navigationTitle(sessions.first?.courseName ?? "Course")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Choose which courses the app and widgets show.
struct CoursesView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(model.timetable.courses) { course in
                        Toggle(isOn: Binding(
                            get: { !model.hiddenCourses.contains(course.id) },
                            set: { model.setCourse(course.id, shown: $0) }
                        )) {
                            CourseLabel(course: course)
                        }
                    }
                } footer: {
                    Text(model.widgetsShareChoices
                         ? "Courses you turn off are hidden everywhere, including in widgets."
                         : "Courses you turn off are hidden in the app. Widgets can’t read this choice on this install, so they keep the usual courses.")
                }
                Section {
                    Button("Update Now") { Task { await model.update() } }
                        .disabled(model.isUpdating)
                } header: {
                    Text("Timetable")
                } footer: {
                    Text("\(model.updateStatus)\nYour school’s timetable is checked every three hours. All times are Paris time.")
                }
            }
            .navigationTitle("Courses")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", systemImage: "checkmark", role: .confirm) { dismiss() }
                }
            }
        }
        .tint(.bordeaux)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}
