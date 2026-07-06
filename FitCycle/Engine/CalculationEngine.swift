import Foundation

struct DailyBudget {
    let intakeLimit: Double
    let dailyDeficitTarget: Double
    let tdee: Double
}

enum PlanValidationResult {
    case valid(adjustedIntakeLimit: Double?)
    case invalidAge
    case invalidBMI(currentBMI: Double)
    case excessiveWeeklyLoss(weeklyLossPercent: Double, maxAllowed: Double)
}

struct CalculationEngine {

    // MARK: - BMR (Mifflin-St Jeor)

    func calculateBMR(weightKg: Double, heightCm: Double, age: Int, gender: Gender) -> Double {
        let base = 10 * weightKg + 6.25 * heightCm - 5.0 * Double(age)
        return gender == .male ? base + 5 : base - 161
    }

    // MARK: - TDEE

    func calculateTDEE(
        bmr: Double,
        activityLevel: ActivityLevel,
        healthKitActiveEnergy: Double?,
        healthKitRestingEnergy: Double?
    ) -> Double {
        if let active = healthKitActiveEnergy, let resting = healthKitRestingEnergy {
            return active + resting
        }
        return bmr * activityLevel.coefficient
    }

    // MARK: - Daily Budget

    func calculateDailyBudget(tdee: Double, targetWeightLossKg: Double, durationDays: Int) -> DailyBudget {
        let totalDeficit = targetWeightLossKg * 7700
        let dailyDeficit = totalDeficit / Double(durationDays)
        let intakeLimit = tdee - dailyDeficit
        return DailyBudget(intakeLimit: intakeLimit, dailyDeficitTarget: dailyDeficit, tdee: tdee)
    }

    // MARK: - BMI

    func calculateBMI(weightKg: Double, heightCm: Double) -> Double {
        let heightM = heightCm / 100.0
        return weightKg / (heightM * heightM)
    }

    // MARK: - Progress

    func calculateProgress(startWeightKg: Double, currentWeightKg: Double, targetWeightKg: Double) -> Double {
        guard startWeightKg != targetWeightKg else { return 0 }
        let progress = (startWeightKg - currentWeightKg) / (startWeightKg - targetWeightKg) * 100
        return max(0, min(100, progress))
    }

    // MARK: - Plan Validation

    func validatePlan(
        currentWeightKg: Double,
        targetWeightKg: Double,
        heightCm: Double,
        age: Int,
        gender: Gender,
        durationDays: Int,
        tdee: Double
    ) -> PlanValidationResult {
        if age < 18 { return .invalidAge }

        let targetBMI = calculateBMI(weightKg: targetWeightKg, heightCm: heightCm)
        if targetBMI < 18.5 { return .invalidBMI(currentBMI: targetBMI) }

        let weightLossKg = currentWeightKg - targetWeightKg
        let weeks = Double(durationDays) / 7.0
        let weeklyLossPercent = (weightLossKg / weeks) / currentWeightKg * 100
        if weeklyLossPercent > 1.5 {
            return .excessiveWeeklyLoss(weeklyLossPercent: weeklyLossPercent, maxAllowed: 1.5)
        }

        let budget = calculateDailyBudget(tdee: tdee, targetWeightLossKg: weightLossKg, durationDays: durationDays)
        let minIntake: Double = gender == .male ? 1500 : 1200
        if budget.intakeLimit < minIntake {
            return .valid(adjustedIntakeLimit: minIntake)
        }

        return .valid(adjustedIntakeLimit: nil)
    }

    // MARK: - Milestone Detection

    func checkMilestone(progress: Double, alreadyAchieved: Set<MilestoneType>) -> MilestoneType? {
        checkAllProgressMilestones(progress: progress, alreadyAchieved: alreadyAchieved).first
    }

    /// Returns ALL qualifying progress thresholds not yet achieved, highest first.
    func checkAllProgressMilestones(progress: Double, alreadyAchieved: Set<MilestoneType>) -> [MilestoneType] {
        let thresholds: [(Double, MilestoneType)] = [
            (100, .progress100), (90, .progress90), (75, .progress75), (50, .progress50),
            (25, .progress25), (10, .progress10), (5, .progress5), (3, .progress3), (1, .progress1)
        ]
        return thresholds.compactMap { progress >= $0.0 && !alreadyAchieved.contains($0.1) ? $0.1 : nil }
    }

    func checkStreakMilestone(consecutiveDays: Int, alreadyAchieved: Set<MilestoneType>) -> MilestoneType? {
        checkAllStreakMilestones(consecutiveDays: consecutiveDays, alreadyAchieved: alreadyAchieved).first
    }

    /// Returns ALL qualifying streak thresholds not yet achieved, highest first.
    func checkAllStreakMilestones(consecutiveDays: Int, alreadyAchieved: Set<MilestoneType>) -> [MilestoneType] {
        let thresholds: [(Int, MilestoneType)] = [
            (100, .streak100), (90, .streak90), (60, .streak60), (50, .streak50), (30, .streak30),
            (21, .streak21), (14, .streak14), (7, .streak7), (3, .streak3)
        ]
        return thresholds.compactMap { consecutiveDays >= $0.0 && !alreadyAchieved.contains($0.1) ? $0.1 : nil }
    }

    func checkLogCountMilestone(count: Int, alreadyAchieved: Set<MilestoneType>) -> MilestoneType? {
        checkAllLogCountMilestones(count: count, alreadyAchieved: alreadyAchieved).first
    }

    /// Returns ALL qualifying food-log thresholds not yet achieved, highest first.
    func checkAllLogCountMilestones(count: Int, alreadyAchieved: Set<MilestoneType>) -> [MilestoneType] {
        let thresholds: [(Int, MilestoneType)] = [
            (1000, .logs1000), (500, .logs500), (365, .logs365), (200, .logs200),
            (100, .logs100), (50, .logs50), (10, .logs10)
        ]
        return thresholds.compactMap { count >= $0.0 && !alreadyAchieved.contains($0.1) ? $0.1 : nil }
    }

    func checkExerciseCountMilestone(count: Int, alreadyAchieved: Set<MilestoneType>) -> MilestoneType? {
        checkAllExerciseCountMilestones(count: count, alreadyAchieved: alreadyAchieved).first
    }

    /// Returns ALL qualifying exercise-count thresholds not yet achieved, highest first.
    func checkAllExerciseCountMilestones(count: Int, alreadyAchieved: Set<MilestoneType>) -> [MilestoneType] {
        let thresholds: [(Int, MilestoneType)] = [
            (200, .exercise200), (100, .exercise100), (50, .exercise50), (20, .exercise20), (5, .exercise5)
        ]
        return thresholds.compactMap { count >= $0.0 && !alreadyAchieved.contains($0.1) ? $0.1 : nil }
    }

    func checkWeightLossMilestone(lostKg: Double, alreadyAchieved: Set<MilestoneType>) -> MilestoneType? {
        checkAllWeightLossMilestones(lostKg: lostKg, alreadyAchieved: alreadyAchieved).first
    }

    /// Returns ALL qualifying absolute weight-loss thresholds not yet achieved, highest first.
    func checkAllWeightLossMilestones(lostKg: Double, alreadyAchieved: Set<MilestoneType>) -> [MilestoneType] {
        let thresholds: [(Double, MilestoneType)] = [
            (50, .weightLoss50), (40, .weightLoss40), (30, .weightLoss30),
            (20, .weightLoss20), (15, .weightLoss15),
            (10, .weightLoss10), (7, .weightLoss7), (5, .weightLoss5),
            (3, .weightLoss3), (2, .weightLoss2), (1, .weightLoss1)
        ]
        return thresholds.compactMap { lostKg >= $0.0 && !alreadyAchieved.contains($0.1) ? $0.1 : nil }
    }
}
