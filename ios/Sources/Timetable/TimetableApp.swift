import SwiftUI
import TimetableCore
import TimetableUI

@main
struct TimetableApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .tint(.bordeaux)
                .onOpenURL { model.open($0) }
                .onChange(of: scenePhase, initial: true) { _, phase in
                    guard phase == .active else { return }
                    model.becameActive()
                }
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        TabView(selection: $model.tab) {
            Tab("Today", systemImage: "sun.max.fill", value: AppModel.Tab.today) { TodayView() }
            Tab("Calendar", systemImage: "calendar", value: AppModel.Tab.calendar) { CalendarView() }
            Tab("Exams", systemImage: "graduationcap.fill", value: AppModel.Tab.exams) { ExamsView() }
            Tab(value: AppModel.Tab.search, role: .search) { SearchView() }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .sheet(item: $model.presented) { SessionDetail(session: $0) }
    }
}
