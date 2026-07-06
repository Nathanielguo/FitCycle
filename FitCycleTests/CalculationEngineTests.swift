import Testing
@testable import FitCycle

struct CalculationEngineTests {
    let engine = CalculationEngine()

    // MARK: - BMR

    @Test func bmrMale() {
        // 10*80 + 6.25*175 - 5*30 + 5 = 800 + 1093.75 - 150 + 5 = 1748.75
        let result = engine.calculateBMR(weightKg: 80, heightCm: 175, age: 30, gender: .male)
        #expect(abs(result - 1748.75) < 0.01)
    }

    @Test func bmrFemale() {
        // 10*60 + 6.25*165 - 5*25 - 161 = 600 + 1031.25 - 125 - 161 = 1345.25
        let result = engine.calculateBMR(weightKg: 60, heightCm: 165, age: 25, gender: .female)
        #expect(abs(result - 1345.25) < 0.01)
    }

    // MARK: - TDEE

    @Test func tdeeWithHealthKit() {
        let result = engine.calculateTDEE(
            bmr: 1500, activityLevel: .sedentary,
            healthKitActiveEnergy: 300, healthKitRestingEnergy: 1600
        )
        #expect(result == 1900)
    }

    @Test func tdeeWithoutHealthKit() {
        // 1500 * 1.2 = 1800
        let result = engine.calculateTDEE(
            bmr: 1500, activityLevel: .sedentary,
            healthKitActiveEnergy: nil, healthKitRestingEnergy: nil
        )
        #expect(abs(result - 1800) < 0.01)
    }

    // MARK: - Daily Budget

    @Test func dailyBudget() {
        // TDEE 2000, lose 1 kg in 10 days
        // total deficit = 7700, daily = 770, intake = 1230
        let result = engine.calculateDailyBudget(tdee: 2000, targetWeightLossKg: 1, durationDays: 10)
        #expect(abs(result.dailyDeficitTarget - 770) < 0.01)
        #expect(abs(result.intakeLimit - 1230) < 0.01)
        #expect(result.tdee == 2000)
    }

    // MARK: - Plan Validation

    @Test func validateInvalidAge() {
        let result = engine.validatePlan(
            currentWeightKg: 70, targetWeightKg: 65,
            heightCm: 170, age: 17, gender: .male,
            durationDays: 90, tdee: 2000
        )
        guard case .invalidAge = result else {
            Issue.record("Expected .invalidAge"); return
        }
    }

    @Test func validateInvalidBMI() {
        // target 45 kg at 170 cm → BMI = 45/2.89 ≈ 15.57 < 18.5
        let result = engine.validatePlan(
            currentWeightKg: 70, targetWeightKg: 45,
            heightCm: 170, age: 25, gender: .male,
            durationDays: 180, tdee: 2000
        )
        guard case .invalidBMI = result else {
            Issue.record("Expected .invalidBMI"); return
        }
    }

    @Test func validateExcessiveWeeklyLoss() {
        // 60 kg → 55 kg in 7 days: (5/1)/60 * 100 = 8.33% >> 1.5%
        let result = engine.validatePlan(
            currentWeightKg: 60, targetWeightKg: 55,
            heightCm: 165, age: 25, gender: .female,
            durationDays: 7, tdee: 2000
        )
        guard case .excessiveWeeklyLoss = result else {
            Issue.record("Expected .excessiveWeeklyLoss"); return
        }
    }

    @Test func validateValid() {
        // Male 80→75 kg at 175 cm, 30 yo, 90 days, TDEE 2500
        // weekly loss ≈ 0.49%, target BMI ≈ 24.5, intake ≈ 2072 > 1500 — all ok
        let result = engine.validatePlan(
            currentWeightKg: 80, targetWeightKg: 75,
            heightCm: 175, age: 30, gender: .male,
            durationDays: 90, tdee: 2500
        )
        guard case .valid(let adjusted) = result else {
            Issue.record("Expected .valid"); return
        }
        #expect(adjusted == nil)
    }

    @Test func validateAdjustedIntakeFemale() {
        // Female, TDEE 1300, 65→64.5 kg in 14 days
        // intake = 1300 - (0.5*7700/14) = 1300 - 275 = 1025 < 1200 → adjusted
        let result = engine.validatePlan(
            currentWeightKg: 65, targetWeightKg: 64.5,
            heightCm: 165, age: 25, gender: .female,
            durationDays: 14, tdee: 1300
        )
        guard case .valid(let adjusted) = result else {
            Issue.record("Expected .valid with adjustment"); return
        }
        #expect(adjusted == 1200)
    }

    @Test func validateAdjustedIntakeMale() {
        // Male, TDEE 1600, 80→79.5 kg in 14 days
        // intake = 1600 - 275 = 1325 < 1500 → adjusted
        let result = engine.validatePlan(
            currentWeightKg: 80, targetWeightKg: 79.5,
            heightCm: 175, age: 25, gender: .male,
            durationDays: 14, tdee: 1600
        )
        guard case .valid(let adjusted) = result else {
            Issue.record("Expected .valid with male adjustment"); return
        }
        #expect(adjusted == 1500)
    }

    // MARK: - BMI

    @Test func bmiCalculation() {
        // 70 kg / 1.70^2 = 70 / 2.89 ≈ 24.22
        let result = engine.calculateBMI(weightKg: 70, heightCm: 170)
        #expect(abs(result - 24.221) < 0.01)
    }

    // MARK: - Progress

    @Test func progressZero() {
        let result = engine.calculateProgress(startWeightKg: 80, currentWeightKg: 80, targetWeightKg: 70)
        #expect(result == 0)
    }

    @Test func progressFifty() {
        let result = engine.calculateProgress(startWeightKg: 80, currentWeightKg: 75, targetWeightKg: 70)
        #expect(result == 50)
    }

    @Test func progressHundred() {
        let result = engine.calculateProgress(startWeightKg: 80, currentWeightKg: 70, targetWeightKg: 70)
        #expect(result == 100)
    }

    @Test func progressClampedAbove100() {
        let result = engine.calculateProgress(startWeightKg: 80, currentWeightKg: 65, targetWeightKg: 70)
        #expect(result == 100)
    }

    @Test func progressDivideByZeroGuard() {
        let result = engine.calculateProgress(startWeightKg: 70, currentWeightKg: 70, targetWeightKg: 70)
        #expect(result == 0)
    }

    // MARK: - Milestone Detection

    @Test func milestoneProgress12Empty() {
        // progress 12% with nothing achieved → highest applicable is progress10
        let result = engine.checkMilestone(progress: 12, alreadyAchieved: [])
        #expect(result == .progress10)
    }

    @Test func milestoneProgress12AlreadyAchieved() {
        // progress10 achieved but progress5 was skipped → backfill returns progress5
        let result = engine.checkMilestone(progress: 12, alreadyAchieved: [.progress10])
        #expect(result == .progress5)
    }

    @Test func milestoneProgress80AllLowerAchieved() {
        // progress 80%, progress75 achieved → highest applicable already done → nil
        let result = engine.checkMilestone(
            progress: 80,
            alreadyAchieved: [.progress1, .progress3, .progress5, .progress10, .progress25, .progress50, .progress75]
        )
        #expect(result == nil)
    }

    @Test func milestoneProgress80BackfillsSkippedLowerTier() {
        // progress75 achieved but progress1/progress3 were skipped → backfill returns progress3 first
        let result = engine.checkMilestone(
            progress: 80,
            alreadyAchieved: [.progress5, .progress10, .progress25, .progress50, .progress75]
        )
        #expect(result == .progress3)
    }

    @Test func milestoneProgress80NewTier() {
        // progress 80%, only lower tiers achieved, progress75 not yet achieved
        let result = engine.checkMilestone(
            progress: 80,
            alreadyAchieved: [.progress5, .progress10, .progress25, .progress50]
        )
        #expect(result == .progress75)
    }

    @Test func progressMilestonesIncludeNewLowAndHighTiers() {
        let result = engine.checkAllProgressMilestones(progress: 95, alreadyAchieved: [.progress1, .progress3])
        #expect(result == [.progress90, .progress75, .progress50, .progress25, .progress10, .progress5])
    }

    // MARK: - Streak Milestone Detection

    @Test func streakMilestone3Days() {
        // 5 consecutive days with nothing achieved → streak3 fires first
        let result = engine.checkStreakMilestone(consecutiveDays: 5, alreadyAchieved: [])
        #expect(result == .streak3)
    }

    @Test func streakMilestone7Days() {
        // streak3 already achieved, 7 days → streak7
        let result = engine.checkStreakMilestone(consecutiveDays: 7, alreadyAchieved: [.streak3])
        #expect(result == .streak7)
    }

    @Test func streakMilestone21WithPrior7() {
        // streak3/7/14 achieved, 21 days → streak21
        let result = engine.checkStreakMilestone(consecutiveDays: 21, alreadyAchieved: [.streak3, .streak7, .streak14])
        #expect(result == .streak21)
    }

    @Test func streakMilestoneBelowThreshold() {
        // 2 consecutive days → below streak3 threshold → nil
        let result = engine.checkStreakMilestone(consecutiveDays: 2, alreadyAchieved: [])
        #expect(result == nil)
    }

    @Test func streakMilestoneAlreadyAchieved() {
        // 21 days with all applicable milestones achieved → nil
        let result = engine.checkStreakMilestone(
            consecutiveDays: 21,
            alreadyAchieved: [.streak3, .streak7, .streak14, .streak21]
        )
        #expect(result == nil)
    }

    @Test func streakMilestoneBackfillsNewTier() {
        // Simulates existing user who has streak7 + streak21 but NOT streak3/14 (upgraded from old version)
        // At 21 days: highest qualifying unachieved = streak14
        let result = engine.checkStreakMilestone(consecutiveDays: 21, alreadyAchieved: [.streak7, .streak21])
        #expect(result == .streak14)
    }

    @Test func streakMilestonesIncludeSixtyAndNinetyDays() {
        let result = engine.checkAllStreakMilestones(
            consecutiveDays: 95,
            alreadyAchieved: [.streak3, .streak7, .streak14, .streak21, .streak30, .streak50]
        )
        #expect(result == [.streak90, .streak60])
    }

    @Test func logCountMilestone() {
        let result = engine.checkLogCountMilestone(count: 52, alreadyAchieved: [.logs10])
        #expect(result == .logs50)
    }

    @Test func logCountMilestonesIncludeFiveHundredAndOneThousand() {
        let result = engine.checkAllLogCountMilestones(
            count: 1000,
            alreadyAchieved: [.logs10, .logs50, .logs100, .logs200, .logs365]
        )
        #expect(result == [.logs1000, .logs500])
    }

    @Test func exerciseCountMilestone() {
        let result = engine.checkExerciseCountMilestone(count: 20, alreadyAchieved: [.exercise5])
        #expect(result == .exercise20)
    }

    @Test func exerciseCountMilestonesIncludeOneHundredAndTwoHundred() {
        let result = engine.checkAllExerciseCountMilestones(
            count: 200,
            alreadyAchieved: [.exercise5, .exercise20, .exercise50]
        )
        #expect(result == [.exercise200, .exercise100])
    }

    @Test func weightLossMilestone() {
        let result = engine.checkWeightLossMilestone(lostKg: 3.5, alreadyAchieved: [.weightLoss1])
        #expect(result == .weightLoss3)
    }

    @Test func weightLossMilestonesIncludeTwoAndSevenKg() {
        let result = engine.checkAllWeightLossMilestones(
            lostKg: 7.5,
            alreadyAchieved: [.weightLoss1, .weightLoss3, .weightLoss5]
        )
        #expect(result == [.weightLoss7, .weightLoss2])
    }

    @Test func weightLossMilestoneNoLoss() {
        let result = engine.checkWeightLossMilestone(lostKg: 0.3, alreadyAchieved: [])
        #expect(result == nil)
    }
}
