import Observation
import SwiftUI
import TimetableCore
import WidgetKit

@MainActor
@Observable
final class AppModel {
    enum Tab: Hashable { case today, calendar, exams, search }
    enum Mode: String, CaseIterable, Identifiable {
        case day = "Day", week = "Week", month = "Month", list = "List"
        var id: Self { self }
    }

    private(set) var timetable: Timetable
    private(set) var hiddenCourses: Set<String>
    private(set) var updatedAt: Date?
    private(set) var isUpdating = false
    private(set) var updateFailed = false

    var tab = Tab.today
    var presented: Session?
    var mode: Mode {
        didSet { UserDefaults.standard.set(mode.rawValue, forKey: "calendar-mode") }
    }
    /// The day the Calendar tab is on. Every mode shows the page that contains it.
    var day: Date

    @ObservationIgnored private let store = TimetableStore.shared
    @ObservationIgnored private var lastActive: Date?

    init() {
        let snapshot = store.loadSnapshot()
        let hidden = store.loadHiddenCourses()
        hiddenCourses = hidden
        updatedAt = snapshot.fetchedAt
        timetable = Timetable(all: snapshot.sessions, hiddenCourses: hidden)
        mode = UserDefaults.standard.string(forKey: "calendar-mode").flatMap(Mode.init) ?? .week
        day = ParisTime.startOfDay(.now)
    }

    var hasTimetable: Bool { !timetable.all.isEmpty }
    /// False when widgets can't read the app's course choices.
    var widgetsShareChoices: Bool { store.isShared }

    func becameActive() {
        // Come back to today after a new day has started, but not in the middle of browsing.
        if let lastActive, !ParisTime.isSameDay(lastActive, .now) { day = ParisTime.startOfDay(.now) }
        lastActive = .now

        // A widget may have saved a newer copy while the app was closed.
        let snapshot = store.loadSnapshot()
        if snapshot.fetchedAt != updatedAt { show(snapshot) }
        if updatedAt.map({ Date.now.timeIntervalSince($0) > 30 * 60 }) ?? true {
            Task { await update() }
        }
    }

    func update() async {
        guard !isUpdating else { return }
        isUpdating = true
        defer { isUpdating = false }
        do {
            let before = timetable.all
            // Its own task, so letting go of pull to refresh doesn't cancel the download.
            let store = store
            let snapshot = try await Task.detached { try await store.update() }.value
            show(snapshot)
            updateFailed = false
            if snapshot.sessions != before { WidgetCenter.shared.reloadAllTimelines() }
        } catch {
            updateFailed = true
        }
    }

    private func show(_ snapshot: Snapshot) {
        updatedAt = snapshot.fetchedAt
        timetable = Timetable(all: snapshot.sessions, hiddenCourses: hiddenCourses)
    }

    func setCourse(_ key: String, shown: Bool) {
        if shown { hiddenCourses.remove(key) } else { hiddenCourses.insert(key) }
        try? store.save(hiddenCourses: hiddenCourses)
        timetable = Timetable(all: timetable.all, hiddenCourses: hiddenCourses)
        WidgetCenter.shared.reloadAllTimelines()
    }

    func open(_ url: URL) {
        guard let link = DeepLink(url) else { return }
        presented = nil
        switch link {
        case .today: tab = .today
        case .exams: tab = .exams
        case .day(let date): show(day: date)
        case .session(let id):
            guard let session = timetable.all.first(where: { $0.id == id }) else { tab = .today; return }
            day = ParisTime.startOfDay(session.start)
            tab = session.isExam ? .exams : .today
            presented = session
        }
    }

    func show(day date: Date) {
        day = ParisTime.startOfDay(date)
        mode = .day
        tab = .calendar
    }

    var updateStatus: String {
        if isUpdating { return "Updating…" }
        guard let updatedAt else { return "Not downloaded yet" }
        let when = "\(ParisTime.relativeDay(updatedAt, now: .now)) at \(ParisTime.time(updatedAt))"
        return updateFailed ? "Couldn’t update. Showing the copy from \(when)." : "Updated \(when)"
    }
}
