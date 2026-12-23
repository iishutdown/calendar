import SwiftUI
import TimetableCore
import TimetableUI

struct CalendarView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            VStack(spacing: 0) {
                Picker("View", selection: $model.mode) {
                    ForEach(AppModel.Mode.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)

                if model.hasTimetable {
                    TimelineView(.everyMinute) { context in
                        switch model.mode {
                        case .day: DayMode(now: context.date)
                        case .week: WeekMode(now: context.date)
                        case .month: MonthMode(now: context.date)
                        case .list: ListMode(now: context.date)
                        }
                    }
                } else {
                    FirstDownloadView()
                }
            }
            .navigationTitle(model.mode == .list ? "All Classes" : ParisTime.month(model.day))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if model.mode != .list {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Today") { model.day = ParisTime.startOfDay(.now) }
                            .disabled(ParisTime.isSameDay(model.day, .now))
                    }
                }
                CoursesButton()
            }
            .sensoryFeedback(.selection, trigger: model.day)
        }
    }
}

// MARK: Paging

/// Pages that swipe sideways, one for each date.
struct Pager<Content: View>: View {
    let pages: [Date]
    @Binding var page: Date
    @ViewBuilder let content: (Date) -> Content
    @State private var visible: Date?

    init(pages: [Date], page: Binding<Date>, @ViewBuilder content: @escaping (Date) -> Content) {
        self.pages = pages
        _page = page
        self.content = content
        _visible = State(initialValue: page.wrappedValue)
    }

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: 0) {
                ForEach(pages, id: \.self) { date in
                    content(date).containerRelativeFrame(.horizontal)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $visible)
        .scrollIndicators(.hidden)
        .onChange(of: visible) { _, new in
            if let new, new != page { page = new }
        }
        .onChange(of: page) { _, new in
            if new != visible { withAnimation(.snappy) { visible = new } }
        }
    }
}

/// Half a year back and a full year ahead, worked out once.
@MainActor
enum Pages {
    static let weeks: [Date] = {
        let monday = ParisTime.monday(of: .now)
        return (-26...52).map { ParisTime.adding(days: $0 * 7, to: monday) }
    }()
    static let days: [Date] = weeks.flatMap { week in (0..<7).map { ParisTime.adding(days: $0, to: week) } }
    static let months: [Date] = {
        let first = ParisTime.firstOfMonth(.now)
        return (-6...12).map { ParisTime.calendar.date(byAdding: .month, value: $0, to: first)! }
    }()
}

private extension AppModel {
    /// Swiping to another week keeps the weekday.
    var week: Date {
        get { ParisTime.monday(of: day) }
        set { day = ParisTime.adding(days: ParisTime.days(from: week, to: day), to: newValue) }
    }
    /// Swiping to another month selects today if it is there, or else the 1st.
    var month: Date {
        get { ParisTime.firstOfMonth(day) }
        set {
            let today = ParisTime.startOfDay(.now)
            day = ParisTime.firstOfMonth(today) == newValue ? today : newValue
        }
    }
}

// MARK: Day

struct DayMode: View {
    let now: Date
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        VStack(spacing: 0) {
            Pager(pages: Pages.weeks, page: $model.week) { week in
                HStack(spacing: 0) {
                    ForEach(0..<7, id: \.self) { offset in
                        let day = ParisTime.adding(days: offset, to: week)
                        DayButton(day: day, now: now, isSelected: day == model.day,
                                  count: model.timetable.sessions(on: day).count) { model.day = day }
                    }
                }
                .padding(.horizontal, 8)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.bottom, 8)

            Divider()

            Pager(pages: Pages.days, page: $model.day) { day in
                let sessions = model.timetable.sessions(on: day)
                ScrollView {
                    if sessions.isEmpty {
                        ContentUnavailableView(
                            "No Classes", systemImage: "cup.and.saucer",
                            description: Text(ParisTime.longDate(day)))
                            .padding(.top, 60)
                    } else {
                        TimeGrid(days: [day], timetable: model.timetable, now: now, isCompact: false) {
                            model.presented = $0
                        }
                        .padding(.trailing, 12)
                        .padding(.vertical, 12)
                    }
                }
            }
        }
    }
}

struct DayButton: View {
    let day: Date
    let now: Date
    let isSelected: Bool
    let count: Int
    let action: () -> Void

    var body: some View {
        let isToday = ParisTime.isSameDay(day, now)
        Button(action: action) {
            VStack(spacing: 4) {
                Text(ParisTime.weekday(day)).font(.caption).foregroundStyle(.secondary)
                Text(ParisTime.dayNumber(day))
                    .font(.title3.weight(isSelected || isToday ? .bold : .regular))
                    .foregroundStyle(isSelected ? AnyShapeStyle(.white) : AnyShapeStyle(isToday ? Color.bordeaux : .primary))
                    .frame(width: 38, height: 38)
                    .background { if isSelected { Circle().fill(Color.bandTop) } }
                Circle()
                    .fill(count > 0 ? Color.secondary : .clear)
                    .frame(width: 5, height: 5)
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "\(isToday ? "Today, " : "")\(ParisTime.longDate(day)), \(count == 0 ? "no classes" : "\(count) class\(count == 1 ? "" : "es")")")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

// MARK: Week

struct WeekMode: View {
    let now: Date
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        Pager(pages: Pages.weeks, page: $model.week) { week in
            let days = model.timetable.weekDays(from: week)
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    Color.clear.frame(width: TimeGrid.gutter, height: 1)
                    ForEach(days, id: \.self) { day in
                        WeekdayHeader(day: day, now: now, count: model.timetable.sessions(on: day).count) {
                            model.show(day: day)
                        }
                    }
                }
                .padding(.trailing, 6)
                .padding(.bottom, 6)
                Divider()
                ScrollView {
                    TimeGrid(days: days, timetable: model.timetable, now: now, isCompact: true) {
                        model.presented = $0
                    }
                    .padding(.trailing, 6)
                    .padding(.vertical, 12)
                }
            }
        }
    }
}

struct WeekdayHeader: View {
    let day: Date
    let now: Date
    let count: Int
    let action: () -> Void

    var body: some View {
        let isToday = ParisTime.isSameDay(day, now)
        Button(action: action) {
            VStack(spacing: 2) {
                Text(ParisTime.weekday(day)).font(.caption).foregroundStyle(.secondary)
                Text(ParisTime.dayNumber(day))
                    .font(.title3.weight(isToday ? .bold : .medium))
                    .foregroundStyle(isToday ? .white : .primary)
                    .frame(width: 34, height: 34)
                    .background { if isToday { Circle().fill(Color.bandTop) } }
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(isToday ? "Today, " : "")\(ParisTime.longDate(day)), \(count) class\(count == 1 ? "" : "es")")
        .accessibilityHint("Shows the day")
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: Time grid

/// Sessions placed at their true times, with a line for now.
struct TimeGrid: View {
    static let gutter: CGFloat = 40

    let days: [Date]
    let timetable: Timetable
    let now: Date
    /// Narrow columns: short names, and the room only.
    let isCompact: Bool
    let onSelect: (Session) -> Void

    @ScaledMetric(relativeTo: .caption) private var hourHeight: CGFloat = 58

    var body: some View {
        let hours = timetable.hourRange(for: timetable.sessions)
        let height = CGFloat(hours.count - 1) * hourHeight
        ZStack(alignment: .topLeading) {
            lines(hours)
            HStack(alignment: .top, spacing: 0) {
                Color.clear.frame(width: Self.gutter, height: height)
                ForEach(days, id: \.self) { day in
                    column(day, hours: hours).frame(maxWidth: .infinity).frame(height: height)
                }
            }
        }
        .frame(height: height)
    }

    private func offset(_ date: Date, _ hours: ClosedRange<Int>) -> CGFloat {
        (ParisTime.hourOfDay(date) - Double(hours.lowerBound)) * hourHeight
    }

    private func lines(_ hours: ClosedRange<Int>) -> some View {
        ForEach(Array(hours), id: \.self) { hour in
            HStack(spacing: 6) {
                Text(String(format: "%02d:00", hour))
                    .font(.caption2)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(width: Self.gutter - 6, alignment: .trailing)
                Rectangle().fill(Color(uiColor: .separator)).frame(height: 0.5)
            }
            .frame(height: 14)
            .offset(y: CGFloat(hour - hours.lowerBound) * hourHeight - 7)
        }
        .accessibilityHidden(true)
    }

    private func column(_ day: Date, hours: ClosedRange<Int>) -> some View {
        GeometryReader { proxy in
            ZStack(alignment: .topLeading) {
                ForEach(Timetable.place(timetable.sessions(on: day))) { placed in
                    let session = placed.session
                    let width = proxy.size.width / CGFloat(placed.laneCount)
                    let top = offset(session.start, hours)
                    SessionBlock(session: session, now: now, isCompact: isCompact) { onSelect(session) }
                        .frame(width: max(0, width - 3), height: max(28, offset(session.end, hours) - top - 2))
                        .offset(x: CGFloat(placed.lane) * width + 1.5, y: top + 1)
                }
                if ParisTime.isSameDay(day, now), Double(hours.lowerBound)...Double(hours.upperBound) ~= ParisTime.hourOfDay(now) {
                    NowLine().offset(y: offset(now, hours) - 4)
                }
            }
        }
    }
}

struct NowLine: View {
    var body: some View {
        HStack(spacing: 0) {
            Circle().frame(width: 8, height: 8)
            Rectangle().frame(height: 2)
        }
        .foregroundStyle(Color.nowLine)
        .padding(.leading, -4)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct SessionBlock: View {
    let session: Session
    let now: Date
    let isCompact: Bool
    let action: () -> Void

    var body: some View {
        let palette = session.palette
        Button(action: action) {
            VStack(alignment: .leading, spacing: isCompact ? 1 : 3) {
                if isCompact {
                    Text(session.shortName).font(.caption2.weight(.semibold))
                    Text(session.shortRoom).font(.caption2).opacity(0.85)
                } else {
                    HStack(spacing: 6) {
                        Text(session.courseName).font(.headline)
                        if session.isExam { ExamBadge(color: palette.text) }
                    }
                    Text("\(session.timeRange) · \(session.roomOrPlaceholder)").font(.subheadline).monospacedDigit()
                    if !session.teachers.isEmpty {
                        Text(session.teachers.joined(separator: ", ")).font(.subheadline).opacity(0.85)
                    }
                }
            }
            .foregroundStyle(palette.text)
            .multilineTextAlignment(.leading)
            .padding(.leading, isCompact ? 7 : 12)
            .padding(.trailing, isCompact ? 3 : 10)
            .padding(.vertical, isCompact ? 4 : 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background {
                palette.fill
                    .overlay {
                        if session.isExam { Hatch(spacing: 12).stroke(palette.accent.opacity(0.22), lineWidth: 4) }
                    }
                    .overlay(alignment: .leading) { palette.accent.frame(width: isCompact ? 3 : 4) }
            }
            .clipShape(.rect(cornerRadius: isCompact ? 7 : 12))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .opacity(session.end <= now ? 0.55 : 1)
        .dynamicTypeSize(...(isCompact ? DynamicTypeSize.xLarge : .accessibility2))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(session.accessibilityText(now: now))
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: Month

struct MonthMode: View {
    let now: Date
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        let sessions = model.timetable.sessions(on: model.day)
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { offset in
                    Text(ParisTime.weekday(ParisTime.adding(days: offset, to: model.week)))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 8)
            .accessibilityHidden(true)

            Pager(pages: Pages.months, page: $model.month) { MonthGrid(month: $0, now: now).padding(.horizontal, 8) }
                .frame(height: MonthGrid.height)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    SectionTitle(ParisTime.longDate(model.day))
                    if sessions.isEmpty {
                        Text("No classes").foregroundStyle(.secondary).padding(.horizontal, 4)
                    } else {
                        DaySchedule(sessions: sessions, now: now)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Color(uiColor: .systemGroupedBackground))
        }
    }
}

struct MonthGrid: View {
    static let rowHeight: CGFloat = 50
    static let height = rowHeight * 6

    let month: Date
    let now: Date
    @Environment(AppModel.self) private var model

    var body: some View {
        let start = ParisTime.monday(of: month)
        VStack(spacing: 0) {
            ForEach(0..<6, id: \.self) { week in
                HStack(spacing: 0) {
                    ForEach(0..<7, id: \.self) { weekday in
                        let day = ParisTime.adding(days: week * 7 + weekday, to: start)
                        // Days of other months stay blank, so each date appears once.
                        if ParisTime.firstOfMonth(day) == month {
                            cell(day)
                        } else {
                            Color.clear.frame(maxWidth: .infinity)
                        }
                    }
                }
                .frame(height: Self.rowHeight)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    private func cell(_ day: Date) -> some View {
        let sessions = model.timetable.sessions(on: day)
        let isSelected = day == model.day
        let isToday = ParisTime.isSameDay(day, now)
        let exams = sessions.filter(\.isExam).count
        return Button { model.day = day } label: {
            VStack(spacing: 3) {
                Text(ParisTime.dayNumber(day))
                    .font(.body.weight(isSelected || isToday ? .bold : .regular))
                    .foregroundStyle(isSelected ? AnyShapeStyle(.white) : AnyShapeStyle(isToday ? Color.bordeaux : .primary))
                    .frame(width: 34, height: 34)
                    .background { if isSelected { Circle().fill(Color.bandTop) } }
                HStack(spacing: 3) {
                    ForEach(sessions.prefix(4)) { session in
                        // Exams are squares, so they stand out without colour.
                        RoundedRectangle(cornerRadius: session.isExam ? 1 : 3)
                            .fill(session.palette.accent)
                            .frame(width: 6, height: 6)
                    }
                }
                .frame(height: 6)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "\(isToday ? "Today, " : "")\(ParisTime.longDate(day)), "
                + (sessions.isEmpty ? "no classes" : "\(sessions.count) class\(sessions.count == 1 ? "" : "es")")
                + (exams > 0 ? ", including an exam" : ""))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

// MARK: List

struct ListMode: View {
    let now: Date
    @Environment(AppModel.self) private var model
    @State private var showsPast = false

    var body: some View {
        let sessions = model.timetable.sessions.filter { showsPast || $0.end > now }
        let hasPast = model.timetable.sessions.contains { $0.end <= now }
        List {
            if hasPast {
                Button(showsPast ? "Hide Past Classes" : "Show Past Classes") { withAnimation { showsPast.toggle() } }
            }
            ForEach(model.timetable.grouped(sessions), id: \.day) { group in
                Section {
                    ForEach(group.sessions) { SessionRow(session: $0, now: now) }
                } header: {
                    Text(ParisTime.isSameDay(group.day, now) ? "Today" : ParisTime.longDate(group.day))
                }
            }
        }
        .overlay {
            if sessions.isEmpty && !hasPast {
                ContentUnavailableView("No Classes", systemImage: "calendar",
                                       description: Text("Turn on a course to see its classes here."))
            }
        }
        .refreshable { await model.update() }
    }
}
