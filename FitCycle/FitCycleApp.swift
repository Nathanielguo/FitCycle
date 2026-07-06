import SwiftUI
import SwiftData
import WidgetKit
import UIKit

private enum FitCycleHomeScreenShortcut {
    static let logWeight = "com.nathanielguo.fitcycle.shortcut.logWeight"
    static let logFood = "com.nathanielguo.fitcycle.shortcut.logFood"
    static let logWater = "com.nathanielguo.fitcycle.shortcut.logWater"

    static func route(for type: String) -> FitCycleWidgetRoute? {
        switch type {
        case logWeight: return .logWeight
        case logFood: return .logFood
        case logWater: return .logWater
        default: return nil
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        if let shortcutItem = options.shortcutItem,
           let route = FitCycleHomeScreenShortcut.route(for: shortcutItem.type) {
            FitCycleWidgetRouteStore.save(route)
        }
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        configuration.delegateClass = ShortcutSceneDelegate.self
        return configuration
    }

    func application(
        _ application: UIApplication,
        performActionFor shortcutItem: UIApplicationShortcutItem,
        completionHandler: @escaping (Bool) -> Void
    ) {
        guard let route = FitCycleHomeScreenShortcut.route(for: shortcutItem.type) else {
            completionHandler(false)
            return
        }
        FitCycleWidgetRouteStore.save(route)
        completionHandler(true)
    }
}

final class ShortcutSceneDelegate: NSObject, UIWindowSceneDelegate {
    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        if let shortcutItem = connectionOptions.shortcutItem {
            handle(shortcutItem)
        }
    }

    func windowScene(
        _ windowScene: UIWindowScene,
        performActionFor shortcutItem: UIApplicationShortcutItem,
        completionHandler: @escaping (Bool) -> Void
    ) {
        completionHandler(handle(shortcutItem))
    }

    @discardableResult
    private func handle(_ shortcutItem: UIApplicationShortcutItem) -> Bool {
        guard let route = FitCycleHomeScreenShortcut.route(for: shortcutItem.type) else {
            return false
        }
        FitCycleWidgetRouteStore.save(route)
        return true
    }
}

@main
struct FitCycleApp: App {

    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @AppStorage("app_language") private var appLanguage = ""
    @AppStorage("app_appearance") private var appAppearance = ""
    @State private var healthSnapshot   = HealthDataSnapshot()
    @State private var milestoneService = MilestoneService()
    @State private var storeService     = StoreService()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        NotificationService.registerDefaults()
        #if DEBUG
        DebugScreenshotSeeder.configureLaunchDefaultsIfNeeded()
        #endif
        configureHomeScreenShortcuts()
    }

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            UserProfile.self,
            Plan.self,
            FoodEntry.self,
            ExerciseEntry.self,
            WeightEntry.self,
            WaterEntry.self,
            CustomFood.self,
            Milestone.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    private var locale: Locale {
        guard !appLanguage.isEmpty else { return .autoupdatingCurrent }
        return Locale(identifier: appLanguage)
    }

    private var preferredColorScheme: ColorScheme? {
        switch appAppearance {
        case "light": return .light
        case "dark":  return .dark
        default:      return nil
        }
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if hasCompletedOnboarding {
                    MainTabView()
                } else {
                    OnboardingContainerView()
                }
            }
            .environment(healthSnapshot)
            .environment(milestoneService)
            .environment(storeService)
            .environment(\.locale, locale)
            .preferredColorScheme(preferredColorScheme)
            .task {
                #if DEBUG
                DebugScreenshotSeeder.seedIfNeeded(context: sharedModelContainer.mainContext)
                #endif
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    Task { @MainActor in
                        // Idempotent backfill: silently insert any skipped lower-tier milestones.
                        milestoneService.backfillLowerMilestones(context: sharedModelContainer.mainContext)
                        await healthSnapshot.refresh()
                        WidgetSnapshotPublisher.publish(
                            context: sharedModelContainer.mainContext,
                            healthSnapshot: healthSnapshot
                        )
                        ControlCenter.shared.reloadAllControls()
                        // Sync latest HealthKit weight to SwiftData (once per day)
                        if let kg = healthSnapshot.latestWeightKg {
                            var desc = FetchDescriptor<WeightEntry>(
                                sortBy: [SortDescriptor(\WeightEntry.date, order: .reverse)]
                            )
                            desc.fetchLimit = 5
                            let recent = (try? sharedModelContainer.mainContext.fetch(desc)) ?? []
                            let todayStart = Calendar.current.startOfDay(for: Date())
                            if !recent.contains(where: { $0.date >= todayStart }) {
                                sharedModelContainer.mainContext.insert(
                                    WeightEntry(date: Date(), weightKg: kg, source: .healthKit)
                                )
                                #if DEBUG
                                print("[HealthKit] Synced weight to SwiftData: \(String(format: "%.2f", kg)) kg")
                                #endif
                                milestoneService.check(context: sharedModelContainer.mainContext)
                            }
                        }
                        await NotificationService.shared.scheduleAllReminders()
                        configureHomeScreenShortcuts()
                    }
                }
            }
        }
        .modelContainer(sharedModelContainer)
    }

    private func configureHomeScreenShortcuts() {
        UIApplication.shared.shortcutItems = [
            UIApplicationShortcutItem(
                type: FitCycleHomeScreenShortcut.logWeight,
                localizedTitle: FitCycleLocalization.string("today.quickLog.weight"),
                localizedSubtitle: nil,
                icon: UIApplicationShortcutIcon(systemImageName: "scalemass.fill"),
                userInfo: nil
            ),
            UIApplicationShortcutItem(
                type: FitCycleHomeScreenShortcut.logFood,
                localizedTitle: FitCycleLocalization.string("today.quickLog.food"),
                localizedSubtitle: nil,
                icon: UIApplicationShortcutIcon(systemImageName: "fork.knife"),
                userInfo: nil
            ),
            UIApplicationShortcutItem(
                type: FitCycleHomeScreenShortcut.logWater,
                localizedTitle: FitCycleLocalization.string("today.quickLog.water"),
                localizedSubtitle: nil,
                icon: UIApplicationShortcutIcon(systemImageName: "drop.fill"),
                userInfo: nil
            ),
        ]
    }
}
