import Foundation

struct FitCycleWidgetSnapshot: Codable, Equatable {
    static let appGroupIdentifier = "group.com.nathanielguo.fitcycle"
    static let storageKey = "fitcycle.widget.snapshot.v1"

    var updatedAt: Date
    var hasPlan: Bool
    var todayIntakeKcal: Double
    var todayBurnKcal: Double
    var todayWaterMl: Double
    var recommendedWaterMl: Double
    var daysRemaining: Int?
    var totalPlanDays: Int?
    var currentPlanDay: Int?
    var weightValue: Double?
    var weightUnit: String
    var weightTrendValue: Double?
    var weightProgressPercent: Double?

    static let placeholder = FitCycleWidgetSnapshot(
        updatedAt: Date(),
        hasPlan: true,
        todayIntakeKcal: 1180,
        todayBurnKcal: 1840,
        todayWaterMl: 1400,
        recommendedWaterMl: 2300,
        daysRemaining: 18,
        totalPlanDays: 30,
        currentPlanDay: 12,
        weightValue: 63.8,
        weightUnit: "kg",
        weightTrendValue: -0.4,
        weightProgressPercent: 42
    )

    static let empty = FitCycleWidgetSnapshot(
        updatedAt: Date(),
        hasPlan: false,
        todayIntakeKcal: 0,
        todayBurnKcal: 0,
        todayWaterMl: 0,
        recommendedWaterMl: 2000,
        daysRemaining: nil,
        totalPlanDays: nil,
        currentPlanDay: nil,
        weightValue: nil,
        weightUnit: "kg",
        weightTrendValue: nil,
        weightProgressPercent: nil
    )
}

enum FitCycleWidgetSnapshotStore {
    static func load() -> FitCycleWidgetSnapshot {
        guard
            let defaults = UserDefaults(suiteName: FitCycleWidgetSnapshot.appGroupIdentifier),
            let data = defaults.data(forKey: FitCycleWidgetSnapshot.storageKey),
            let snapshot = try? JSONDecoder().decode(FitCycleWidgetSnapshot.self, from: data)
        else {
            return .empty
        }
        return snapshot
    }

    static func save(_ snapshot: FitCycleWidgetSnapshot) {
        guard
            let defaults = UserDefaults(suiteName: FitCycleWidgetSnapshot.appGroupIdentifier),
            let data = try? JSONEncoder().encode(snapshot)
        else {
            return
        }
        defaults.set(data, forKey: FitCycleWidgetSnapshot.storageKey)
    }
}

enum FitCycleWidgetRoute: String {
    case quickLog = "quick-log"
    case logFood = "log-food"
    case logWater = "log-water"
    case logWeight = "log-weight"
}

enum FitCycleWidgetRouteStore {
    private static let pendingRouteKey = "fitcycle.widget.pendingRoute.v1"
    static let routeDidChangeNotification = Notification.Name("FitCycleWidgetRouteStore.routeDidChange")

    static func save(_ route: FitCycleWidgetRoute) {
        UserDefaults(suiteName: FitCycleWidgetSnapshot.appGroupIdentifier)?
            .set(route.rawValue, forKey: pendingRouteKey)
        NotificationCenter.default.post(name: routeDidChangeNotification, object: nil)
    }

    static func peekPendingRoute() -> FitCycleWidgetRoute? {
        guard
            let rawValue = UserDefaults(suiteName: FitCycleWidgetSnapshot.appGroupIdentifier)?
                .string(forKey: pendingRouteKey)
        else {
            return nil
        }
        return FitCycleWidgetRoute(rawValue: rawValue)
    }

    static func consumePendingRoute() -> FitCycleWidgetRoute? {
        guard
            let defaults = UserDefaults(suiteName: FitCycleWidgetSnapshot.appGroupIdentifier),
            let rawValue = defaults.string(forKey: pendingRouteKey)
        else {
            return nil
        }
        defaults.removeObject(forKey: pendingRouteKey)
        return FitCycleWidgetRoute(rawValue: rawValue)
    }
}
