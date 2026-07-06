#if DEBUG
import Foundation
import SwiftData

enum DebugScreenshotSeeder {
    private static let launchArgument = "--fitcycle-demo-screenshots"
    private static let seedVersion = "2026-07-05.readme.v1"
    private static let seedVersionKey = "fitcycle_debug_seed_version"

    static var isEnabled: Bool {
        CommandLine.arguments.contains(launchArgument)
        || ProcessInfo.processInfo.environment["FITCYCLE_DEMO_SCREENSHOTS"] == "1"
    }

    static var initialTab: Int {
        guard isEnabled else { return 0 }
        guard let rawValue = value(forArgument: "--fitcycle-screenshot-tab=") else { return 0 }
        switch rawValue {
        case "today": return 0
        case "log": return 1
        case "trends": return 2
        case "profile": return 3
        default: return Int(rawValue) ?? 0
        }
    }

    static func configureLaunchDefaultsIfNeeded() {
        guard isEnabled else { return }
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
        UserDefaults.standard.set("zh-Hans", forKey: "app_language")
        UserDefaults.standard.set("light", forKey: "app_appearance")
        UserDefaults.standard.set(false, forKey: "healthKitRequested")
    }

    @MainActor
    static func seedIfNeeded(context: ModelContext) {
        guard isEnabled else { return }
        guard UserDefaults.standard.string(forKey: seedVersionKey) != seedVersion else { return }

        deleteAll(Milestone.self, context: context)
        deleteAll(FoodEntry.self, context: context)
        deleteAll(ExerciseEntry.self, context: context)
        deleteAll(WaterEntry.self, context: context)
        deleteAll(WeightEntry.self, context: context)
        deleteAll(Plan.self, context: context)
        deleteAll(CustomFood.self, context: context)
        deleteAll(UserProfile.self, context: context)

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let birthDate = calendar.date(from: DateComponents(year: 1994, month: 5, day: 12)) ?? Date()
        let planStart = calendar.date(byAdding: .day, value: -20, to: today) ?? today

        let profile = UserProfile(
            gender: .male,
            birthDate: birthDate,
            heightCm: 178,
            activityLevel: .moderate,
            preferredWeightUnit: .kilogram,
            appearance: .light,
            language: .zhHans,
            nickname: "Nathaniel"
        )
        context.insert(profile)

        let completedPlan = Plan(
            startDate: calendar.date(byAdding: .day, value: -110, to: today) ?? today,
            duration: .m3,
            startWeightKg: 84,
            targetWeightKg: 80,
            status: .completed,
            createdAt: calendar.date(byAdding: .day, value: -110, to: today) ?? today
        )
        let activePlan = Plan(
            startDate: planStart,
            duration: .m3,
            startWeightKg: 80,
            targetWeightKg: 72,
            status: .active,
            cheatDayEnabled: true,
            cheatDayWeekday: 7,
            intermittentFastingMode: .sixteenEight,
            createdAt: planStart
        )
        context.insert(completedPlan)
        context.insert(activePlan)

        seedWeights(today: today, calendar: calendar, context: context)
        seedFood(today: today, calendar: calendar, context: context)
        seedExercise(today: today, calendar: calendar, context: context)
        seedWater(today: today, calendar: calendar, context: context)
        seedMilestones(plan: activePlan, today: today, calendar: calendar, context: context)

        try? context.save()
        UserDefaults.standard.set(seedVersion, forKey: seedVersionKey)
    }

    private static func seedWeights(today: Date, calendar: Calendar, context: ModelContext) {
        let values: [Double] = [80.0, 79.6, 79.2, 78.9, 78.4, 78.1, 77.8, 77.3, 76.8]
        for (offset, weight) in values.enumerated() {
            let daysAgo = 20 - min(offset * 2, 20)
            let day = calendar.date(byAdding: .day, value: -daysAgo, to: today) ?? today
            context.insert(WeightEntry(date: withTime(day, hour: 7, minute: 30, calendar: calendar), weightKg: weight, source: .manual))
        }
        context.insert(WeightEntry(date: withTime(today, hour: 7, minute: 20, calendar: calendar), weightKg: 76.8, source: .manual))
    }

    private static func seedFood(today: Date, calendar: Calendar, context: ModelContext) {
        let recentMeals: [(Int, MealType, String, String, Double, Double, Double, Double, Int)] = [
            (0, .breakfast, "燕麦牛奶鸡蛋早餐", "Oat milk egg breakfast", 410, 24, 48, 12, 8),
            (0, .lunch, "鸡胸肉糙米饭", "Chicken breast brown rice bowl", 520, 42, 56, 11, 12),
            (0, .dinner, "番茄牛肉蔬菜汤", "Tomato beef vegetable soup", 460, 34, 32, 16, 18),
            (0, .snack, "无糖酸奶蓝莓", "Unsweetened yogurt with blueberries", 180, 14, 18, 5, 16)
        ]
        recentMeals.forEach { item in
            insertFood(item, today: today, calendar: calendar, context: context)
        }

        for dayOffset in 1...7 {
            insertFood((dayOffset, .breakfast, "全麦三明治", "Whole wheat sandwich", 360, 22, 42, 9, 8), today: today, calendar: calendar, context: context)
            insertFood((dayOffset, .dinner, "清炒虾仁时蔬", "Shrimp with seasonal vegetables", 480, 36, 28, 18, 18), today: today, calendar: calendar, context: context)
        }
    }

    private static func insertFood(
        _ item: (dayOffset: Int, meal: MealType, zh: String, en: String, kcal: Double, protein: Double, carbs: Double, fat: Double, hour: Int),
        today: Date,
        calendar: Calendar,
        context: ModelContext
    ) {
        let day = calendar.date(byAdding: .day, value: -item.dayOffset, to: today) ?? today
        context.insert(FoodEntry(
            date: withTime(day, hour: item.hour, minute: 20, calendar: calendar),
            mealType: item.meal,
            foodNameZh: item.zh,
            foodNameEn: item.en,
            unitLabel: "1份",
            kcal: item.kcal,
            protein: item.protein,
            carbs: item.carbs,
            fat: item.fat,
            source: .custom
        ))
    }

    private static func seedExercise(today: Date, calendar: Calendar, context: ModelContext) {
        let sessions: [(Int, String, String, Double, Double)] = [
            (0, "jog", "慢跑(8km/h)", 42, 420),
            (1, "jog", "慢跑(8km/h)", 35, 340),
            (3, "jog", "慢跑(8km/h)", 38, 360),
            (5, "jog", "慢跑(8km/h)", 32, 310)
        ]
        for session in sessions {
            let day = calendar.date(byAdding: .day, value: -session.0, to: today) ?? today
            context.insert(ExerciseEntry(
                date: withTime(day, hour: 19, minute: 10, calendar: calendar),
                exerciseId: session.1,
                exerciseNameZh: session.2,
                durationMinutes: session.3,
                kcal: session.4,
                source: .manual
            ))
        }
    }

    private static func seedWater(today: Date, calendar: Calendar, context: ModelContext) {
        for dayOffset in 0...7 {
            let day = calendar.date(byAdding: .day, value: -dayOffset, to: today) ?? today
            let amount = dayOffset == 0 ? 2100.0 : 1800.0 + Double(dayOffset % 3) * 150.0
            context.insert(WaterEntry(
                date: withTime(day, hour: 14, minute: 0, calendar: calendar),
                milliliters: amount,
                note: "饮水",
                source: .manual
            ))
        }
    }

    private static func seedMilestones(plan: Plan, today: Date, calendar: Calendar, context: ModelContext) {
        let achieved: [MilestoneType] = [
            .firstLog, .firstExercise, .firstWeight, .activeDay, .allMeals,
            .progress1, .progress3, .progress5, .progress10, .progress25,
            .streak3, .streak7,
            .logs10,
            .weightLoss1, .weightLoss2, .weightLoss3,
            .earlyBreakfast3, .earlyBreakfast7, .perfectDay,
            .weeklyActive, .dataFullWeek,
            .cycleComplete, .secondCycle
        ]
        for (index, type) in achieved.enumerated() {
            let date = calendar.date(byAdding: .day, value: -max(0, achieved.count - index - 1), to: today) ?? today
            context.insert(Milestone(planId: plan.id, type: type, achievedAt: date))
        }
    }

    private static func deleteAll<T: PersistentModel>(_ model: T.Type, context: ModelContext) {
        let descriptor = FetchDescriptor<T>()
        let items = (try? context.fetch(descriptor)) ?? []
        items.forEach { context.delete($0) }
    }

    private static func value(forArgument prefix: String) -> String? {
        CommandLine.arguments
            .first { $0.hasPrefix(prefix) }
            .map { String($0.dropFirst(prefix.count)) }
    }

    private static func withTime(_ date: Date, hour: Int, minute: Int, calendar: Calendar) -> Date {
        calendar.date(bySettingHour: hour, minute: minute, second: 0, of: date) ?? date
    }
}
#endif
