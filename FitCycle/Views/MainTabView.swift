import SwiftUI

struct MainTabView: View {
    @Environment(MilestoneService.self) private var milestoneService
    @Environment(\.scenePhase) private var scenePhase
    #if DEBUG
    @State private var selectedTab = DebugScreenshotSeeder.initialTab
    #else
    @State private var selectedTab = 0
    #endif

    var body: some View {
        @Bindable var ms = milestoneService
        TabView(selection: $selectedTab) {
            TodayView(switchToProfile: { selectedTab = 3 })
                .tabItem { Label("tab.today", systemImage: "house.fill") }
                .tag(0)
                .toolbarBackground(.ultraThinMaterial, for: .tabBar)

            LogHomeView()
                .tabItem { Label("tab.log", systemImage: "plus.circle.fill") }
                .tag(1)
                .toolbarBackground(.ultraThinMaterial, for: .tabBar)

            TrendsView()
                .tabItem { Label("tab.trends", systemImage: "chart.xyaxis.line") }
                .tag(2)
                .toolbarBackground(.ultraThinMaterial, for: .tabBar)

            ProfileView()
                .tabItem { Label("tab.profile", systemImage: "person.fill") }
                .tag(3)
                .toolbarBackground(.ultraThinMaterial, for: .tabBar)
        }
        .fullScreenCover(item: $ms.pendingCelebration) { type in
            CelebrationView(milestoneType: type)
        }
        .sensoryFeedback(.selection, trigger: selectedTab)
        .onAppear(perform: routeToLogIfNeeded)
        .onReceive(NotificationCenter.default.publisher(for: FitCycleWidgetRouteStore.routeDidChangeNotification)) { _ in
            routeToLogIfNeeded()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                routeToLogIfNeeded()
            }
        }
    }

    private func routeToLogIfNeeded() {
        switch FitCycleWidgetRouteStore.peekPendingRoute() {
        case .quickLog, .logFood, .logWater, .logWeight:
            selectedTab = 1
        case nil:
            break
        }
    }

}
