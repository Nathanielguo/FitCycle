import Foundation
import SwiftData

// MilestoneType needs Identifiable for fullScreenCover(item:)
extension MilestoneType: Identifiable {
    public var id: String { rawValue }
}

@Observable
final class MilestoneService {

    var pendingCelebration: MilestoneType? = nil

    private let engine = CalculationEngine()

    /// Call after inserting any FoodEntry, ExerciseEntry, or WeightEntry.
    func check(context: ModelContext) {
        guard let plan = activePlan(context: context) else { return }

        let existing = milestones(context: context, planId: plan.id)
        let achieved = Set(existing.map { $0.type })

        // Fetch all entries once for efficiency
        let allFood     = (try? context.fetch(FetchDescriptor<FoodEntry>())) ?? []
        let allExercise = (try? context.fetch(FetchDescriptor<ExerciseEntry>())) ?? []
        let wDesc = FetchDescriptor<WeightEntry>(sortBy: [SortDescriptor(\.date, order: .reverse)])
        let allWeights  = (try? context.fetch(wDesc)) ?? []

        let foodSince    = allFood.filter     { $0.date >= plan.startDate }
        let exSince      = allExercise.filter { $0.date >= plan.startDate }
        let weightsSince = allWeights.filter  { $0.date >= plan.startDate }
        let currentKg    = allWeights.first?.weightKg ?? plan.startWeightKg

        func fire(_ type: MilestoneType) {
            insert(type, plan: plan, context: context)
            pendingCelebration = type
        }

        // Silently insert a milestone without triggering celebration
        func silentInsert(_ type: MilestoneType) {
            insert(type, plan: plan, context: context)
        }

        // 1. First-time milestones (highest priority — most exciting for new users)
        if !achieved.contains(.firstLog) && !foodSince.isEmpty {
            fire(.firstLog); return
        }
        if !achieved.contains(.firstExercise) && !exSince.isEmpty {
            fire(.firstExercise); return
        }
        if !achieved.contains(.firstWeight) && !weightsSince.isEmpty {
            fire(.firstWeight); return
        }
        if !achieved.contains(.activeDay) && hasActiveDayOverlap(food: foodSince, exercise: exSince) {
            fire(.activeDay); return
        }
        if !achieved.contains(.allMeals) && hasAllMealsDay(food: foodSince) {
            fire(.allMeals); return
        }

        // 2. Weight-loss progress (%) — backfill all skipped thresholds, celebrate only highest
        let progress = engine.calculateProgress(
            startWeightKg:   plan.startWeightKg,
            currentWeightKg: currentKg,
            targetWeightKg:  plan.targetWeightKg
        )
        let qualifyingProgress = engine.checkAllProgressMilestones(progress: progress, alreadyAchieved: achieved)
        if !qualifyingProgress.isEmpty {
            qualifyingProgress.dropFirst().forEach { silentInsert($0) }
            fire(qualifyingProgress[0]); return
        }

        // 3. Absolute weight lost (kg) — backfill all skipped thresholds, celebrate only highest
        // Uses historical max across ALL weight entries (not just this plan's start),
        // so multi-cycle users can unlock the 15/20/30/40/50 kg tiers.
        let historicalMaxKg = allWeights.map { $0.weightKg }.max() ?? plan.startWeightKg
        let lostKg = max(0, historicalMaxKg - currentKg)
        let qualifyingWeightLoss = engine.checkAllWeightLossMilestones(lostKg: lostKg, alreadyAchieved: achieved)
        if !qualifyingWeightLoss.isEmpty {
            qualifyingWeightLoss.dropFirst().forEach { silentInsert($0) }
            fire(qualifyingWeightLoss[0]); return
        }

        // 4. Consecutive-day streak — backfill all skipped thresholds, celebrate only highest
        let streak = consecutiveDays(food: foodSince, exercise: exSince, since: plan.startDate)
        let qualifyingStreaks = engine.checkAllStreakMilestones(consecutiveDays: streak, alreadyAchieved: achieved)
        if !qualifyingStreaks.isEmpty {
            qualifyingStreaks.dropFirst().forEach { silentInsert($0) }
            fire(qualifyingStreaks[0]); return
        }

        // 5. Total food-entry count — backfill all skipped thresholds, celebrate only highest
        let qualifyingLogCounts = engine.checkAllLogCountMilestones(count: foodSince.count, alreadyAchieved: achieved)
        if !qualifyingLogCounts.isEmpty {
            qualifyingLogCounts.dropFirst().forEach { silentInsert($0) }
            fire(qualifyingLogCounts[0]); return
        }

        // 6. Total exercise-session count — backfill all skipped thresholds, celebrate only highest
        let qualifyingExerciseCounts = engine.checkAllExerciseCountMilestones(count: exSince.count, alreadyAchieved: achieved)
        if !qualifyingExerciseCounts.isEmpty {
            qualifyingExerciseCounts.dropFirst().forEach { silentInsert($0) }
            fire(qualifyingExerciseCounts[0]); return
        }

        // 7. Diet habits
        if !achieved.contains(.earlyBreakfast3) && hasEarlyBreakfast3Days(food: foodSince) {
            fire(.earlyBreakfast3); return
        }
        if !achieved.contains(.earlyBreakfast7) && earlyBreakfastDayCount(food: foodSince) >= 7 {
            fire(.earlyBreakfast7); return
        }
        if !achieved.contains(.perfectDay) && hasPerfectDay(food: foodSince, exercise: exSince, weights: weightsSince) {
            fire(.perfectDay); return
        }

        // 8. Exercise variety & frequency
        if !achieved.contains(.exerciseVariety3) && exerciseVarietyCount(exercise: exSince) >= 3 {
            fire(.exerciseVariety3); return
        }
        if !achieved.contains(.exerciseVariety5) && exerciseVarietyCount(exercise: exSince) >= 5 {
            fire(.exerciseVariety5); return
        }
        if !achieved.contains(.weeklyActive) && hasWeeklyActive3(exercise: exSince) {
            fire(.weeklyActive); return
        }

        // 9. Data completeness
        if !achieved.contains(.dataFullWeek) && hasDataFullWeek(food: foodSince, exercise: exSince) {
            fire(.dataFullWeek); return
        }
        if !achieved.contains(.dataFullMonth) && consecutiveDays(food: foodSince, exercise: exSince, since: plan.startDate) >= 30 {
            fire(.dataFullMonth); return
        }

        // 10. Cycle achievements
        let allPlans = (try? context.fetch(FetchDescriptor<Plan>())) ?? []
        if !achieved.contains(.cycleComplete) && allPlans.contains(where: { $0.status == .completed }) {
            fire(.cycleComplete); return
        }
        if !achieved.contains(.secondCycle) && allPlans.count >= 2 {
            fire(.secondCycle); return
        }
        if !achieved.contains(.thirdCycle) && allPlans.count >= 3 {
            fire(.thirdCycle)
        }
    }

    // MARK: - One-time retroactive backfill

    /// Silently inserts any lower-tier milestones that were skipped before the cascade logic existed.
    /// Safe to call on every launch; no-ops when nothing is missing.
    func backfillLowerMilestones(context: ModelContext) {
        guard let plan = activePlan(context: context) else { return }
        let existing = milestones(context: context, planId: plan.id)
        let achieved = Set(existing.map { $0.type })

        backfillSkippedLowerTiers([
            .progress1, .progress3, .progress5, .progress10, .progress25, .progress50, .progress75, .progress90, .progress100
        ], achieved: achieved, plan: plan, context: context)
        backfillSkippedLowerTiers([
            .streak3, .streak7, .streak14, .streak21, .streak30, .streak50, .streak60, .streak90, .streak100
        ], achieved: achieved, plan: plan, context: context)
        backfillSkippedLowerTiers([
            .logs10, .logs50, .logs100, .logs200, .logs365, .logs500, .logs1000
        ], achieved: achieved, plan: plan, context: context)
        backfillSkippedLowerTiers([
            .exercise5, .exercise20, .exercise50, .exercise100, .exercise200
        ], achieved: achieved, plan: plan, context: context)
        backfillSkippedLowerTiers([
            .weightLoss1, .weightLoss2, .weightLoss3, .weightLoss5, .weightLoss7, .weightLoss10,
            .weightLoss15, .weightLoss20, .weightLoss30, .weightLoss40, .weightLoss50
        ], achieved: achieved, plan: plan, context: context)

        try? context.save()
    }

    // MARK: - Private helpers

    private func activePlan(context: ModelContext) -> Plan? {
        (try? context.fetch(FetchDescriptor<Plan>()))?.first { $0.status == .active }
    }

    private func milestones(context: ModelContext, planId: UUID) -> [Milestone] {
        ((try? context.fetch(FetchDescriptor<Milestone>())) ?? [])
            .filter { $0.planId == planId }
    }

    /// True if at least one calendar day has both a food entry and an exercise entry.
    private func hasActiveDayOverlap(food: [FoodEntry], exercise: [ExerciseEntry]) -> Bool {
        let cal = Calendar.current
        let foodDays = Set(food.map { cal.startOfDay(for: $0.date) })
        let exDays   = Set(exercise.map { cal.startOfDay(for: $0.date) })
        return !foodDays.isDisjoint(with: exDays)
    }

    /// True if at least one calendar day has food entries covering all 4 meal types.
    private func hasAllMealsDay(food: [FoodEntry]) -> Bool {
        let cal = Calendar.current
        let byDay = Dictionary(grouping: food) { cal.startOfDay(for: $0.date) }
        return byDay.values.contains { entries in
            Set(entries.map { $0.mealType }).count == MealType.allCases.count
        }
    }

    private func consecutiveDays(food: [FoodEntry], exercise: [ExerciseEntry], since start: Date) -> Int {
        let cal = Calendar.current
        var recorded = Set<Date>()
        for e in food     { recorded.insert(cal.startOfDay(for: e.date)) }
        for e in exercise { recorded.insert(cal.startOfDay(for: e.date)) }

        var day = cal.startOfDay(for: Date())
        if !recorded.contains(day) {
            day = cal.date(byAdding: .day, value: -1, to: day)!
        }
        var count = 0
        let startDay = cal.startOfDay(for: start)
        while recorded.contains(day) && day >= startDay {
            count += 1
            day = cal.date(byAdding: .day, value: -1, to: day)!
        }
        return count
    }

    private func insert(_ type: MilestoneType, plan: Plan, context: ModelContext) {
        let existing = milestones(context: context, planId: plan.id)
        guard !existing.contains(where: { $0.type == type }) else { return }
        let m = Milestone(planId: plan.id, type: type)
        context.insert(m)
    }

    private func backfillSkippedLowerTiers(_ tiers: [MilestoneType], achieved: Set<MilestoneType>, plan: Plan, context: ModelContext) {
        guard let highestIdx = tiers.lastIndex(where: { achieved.contains($0) }) else { return }
        tiers[0..<highestIdx].forEach { type in
            if !achieved.contains(type) {
                insert(type, plan: plan, context: context)
            }
        }
    }

    // MARK: - New milestone helpers (Phase 7-9)

    private func hasEarlyBreakfast3Days(food: [FoodEntry]) -> Bool {
        earlyBreakfastDayCount(food: food) >= 3
    }

    private func earlyBreakfastDayCount(food: [FoodEntry]) -> Int {
        let cal = Calendar.current
        let earlyDays = food.filter {
            $0.mealType == .breakfast && cal.component(.hour, from: $0.date) < 9
        }
        return Set(earlyDays.map { cal.startOfDay(for: $0.date) }).count
    }

    private func hasPerfectDay(food: [FoodEntry], exercise: [ExerciseEntry], weights: [WeightEntry]) -> Bool {
        let cal = Calendar.current
        let exDays = Set(exercise.map { cal.startOfDay(for: $0.date) })
        let wtDays = Set(weights.map { cal.startOfDay(for: $0.date) })
        let byDay = Dictionary(grouping: food) { cal.startOfDay(for: $0.date) }
        return byDay.contains { (day, entries) in
            let meals = Set(entries.map { $0.mealType })
            let hasMainMeals = meals.contains(.breakfast) && meals.contains(.lunch) && meals.contains(.dinner)
            return hasMainMeals && exDays.contains(day) && wtDays.contains(day)
        }
    }

    private func exerciseVarietyCount(exercise: [ExerciseEntry]) -> Int {
        let manual = exercise.filter { $0.source == .manual }
        return Set(manual.map { $0.exerciseId ?? $0.exerciseNameZh }).count
    }

    private func hasWeeklyActive3(exercise: [ExerciseEntry]) -> Bool {
        let cal = Calendar.current
        let exDayDates = exercise.map { cal.startOfDay(for: $0.date) }
        let byWeek = Dictionary(grouping: exDayDates) { day -> Date in
            let comps = cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: day)
            return cal.date(from: comps) ?? day
        }
        return byWeek.values.contains { Set($0).count >= 3 }
    }

    private func hasDataFullWeek(food: [FoodEntry], exercise: [ExerciseEntry]) -> Bool {
        let cal = Calendar.current
        var recordedDays = Set<Date>()
        food.forEach { recordedDays.insert(cal.startOfDay(for: $0.date)) }
        exercise.forEach { recordedDays.insert(cal.startOfDay(for: $0.date)) }
        let byWeek = Dictionary(grouping: Array(recordedDays)) { day -> Date in
            let comps = cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: day)
            return cal.date(from: comps) ?? day
        }
        return byWeek.values.contains { $0.count == 7 }
    }
}
