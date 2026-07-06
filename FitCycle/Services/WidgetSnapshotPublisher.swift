import Foundation
import SwiftData
import WidgetKit

enum WidgetSnapshotPublisher {
    static func publish(context: ModelContext, healthSnapshot: HealthDataSnapshot) {
        let calendar = Calendar.current
        let now = Date()
        let start = calendar.startOfDay(for: now)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? now

        let profile = fetchFirst(UserProfile.self, context: context)
        let plans = fetchAll(Plan.self, context: context)
        let activePlan = plans.first { $0.status == .active }
        let todayFood = fetchTodayFood(start: start, end: end, context: context)
        let todayWater = fetchTodayWater(start: start, end: end, context: context)
        let weights = fetchWeights(context: context, limit: 7)

        let totalIntake = todayFood.reduce(0) { $0 + $1.kcal }
        let totalWater = todayWater.reduce(0) { $0 + $1.milliliters }
        let currentWeightKg = weights.first?.weightKg ?? activePlan?.startWeightKg ?? 65
        let burn = profile.map {
            healthSnapshot.displayTotalBurn(for: now, profile: $0, currentWeightKg: currentWeightKg)
        } ?? 2000
        let recommendedWater = recommendedWaterMl(profile: profile, currentWeightKg: currentWeightKg)
        let unit = profile?.preferredWeightUnit ?? .kilogram
        let latestWeightValue = weights.first.map { unit.displayValue(fromKg: $0.weightKg) }
        let trendValue = weightTrendValue(weights: weights, unit: unit)
        let progress = activePlan.flatMap { plan -> Double? in
            guard let latest = weights.first?.weightKg else { return nil }
            return CalculationEngine().calculateProgress(
                startWeightKg: plan.startWeightKg,
                currentWeightKg: latest,
                targetWeightKg: plan.targetWeightKg
            )
        }

        let planTiming = activePlan.map { timing(for: $0, calendar: calendar, now: now) }

        let snapshot = FitCycleWidgetSnapshot(
            updatedAt: now,
            hasPlan: activePlan != nil,
            todayIntakeKcal: totalIntake,
            todayBurnKcal: burn,
            todayWaterMl: totalWater,
            recommendedWaterMl: recommendedWater,
            daysRemaining: planTiming?.daysRemaining,
            totalPlanDays: planTiming?.totalDays,
            currentPlanDay: planTiming?.currentDay,
            weightValue: latestWeightValue,
            weightUnit: unit.symbol,
            weightTrendValue: trendValue,
            weightProgressPercent: progress,
        )

        FitCycleWidgetSnapshotStore.save(snapshot)
        WidgetCenter.shared.reloadTimelines(ofKind: "FitCycleTodayWidget")
    }

    private static func fetchFirst<T: PersistentModel>(_ model: T.Type, context: ModelContext) -> T? {
        var descriptor = FetchDescriptor<T>()
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    private static func fetchAll<T: PersistentModel>(_ model: T.Type, context: ModelContext) -> [T] {
        (try? context.fetch(FetchDescriptor<T>())) ?? []
    }

    private static func fetchWeights(context: ModelContext, limit: Int) -> [WeightEntry] {
        var descriptor = FetchDescriptor<WeightEntry>(
            sortBy: [SortDescriptor(\WeightEntry.date, order: .reverse)]
        )
        descriptor.fetchLimit = limit
        return (try? context.fetch(descriptor)) ?? []
    }

    private static func fetchTodayFood(start: Date, end: Date, context: ModelContext) -> [FoodEntry] {
        var descriptor = FetchDescriptor<FoodEntry>(
            predicate: #Predicate<FoodEntry> { entry in
                entry.date >= start && entry.date < end
            }
        )
        descriptor.fetchLimit = 200
        return (try? context.fetch(descriptor)) ?? []
    }

    private static func fetchTodayWater(start: Date, end: Date, context: ModelContext) -> [WaterEntry] {
        var descriptor = FetchDescriptor<WaterEntry>(
            predicate: #Predicate<WaterEntry> { entry in
                entry.date >= start && entry.date < end
            }
        )
        descriptor.fetchLimit = 200
        return (try? context.fetch(descriptor)) ?? []
    }

    private static func recommendedWaterMl(profile: UserProfile?, currentWeightKg: Double) -> Double {
        guard let profile else { return 2000 }
        let base = currentWeightKg * 35
        let activityBonus: Double
        switch profile.activityLevel {
        case .sedentary: activityBonus = 0
        case .light: activityBonus = 200
        case .moderate: activityBonus = 400
        case .active: activityBonus = 600
        }
        return min(max(base + activityBonus, 1500), 4000)
    }

    private static func weightTrendValue(weights: [WeightEntry], unit: WeightDisplayUnit) -> Double? {
        guard weights.count >= 2, let latest = weights.first, let previous = weights.dropFirst().first else {
            return nil
        }
        return unit.displayValue(fromKg: latest.weightKg - previous.weightKg)
    }

    private static func timing(for plan: Plan, calendar: Calendar, now: Date) -> (currentDay: Int, totalDays: Int, daysRemaining: Int) {
        let daysPassed = max(0, calendar.dateComponents([.day], from: plan.startDate, to: now).day ?? 0)
        let totalDays = plan.duration.days
        return (
            currentDay: min(daysPassed + 1, totalDays),
            totalDays: totalDays,
            daysRemaining: max(0, totalDays - daysPassed - 1)
        )
    }
}
