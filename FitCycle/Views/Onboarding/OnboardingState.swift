import Foundation
import Observation

@Observable
final class OnboardingState {

    // MARK: Step 2 – Basic Info
    var nickname: String = ""
    var gender: Gender = .male
    var birthDate: Date = Calendar.current.date(byAdding: .year, value: -25, to: Date()) ?? Date()
    var heightCm: Double = 170
    var weightKg: Double = 70.0

    // MARK: Step 3 – Goal
    var targetWeightKg: Double = 65.0
    var duration: PlanDuration = .m3
    var bmiAlertConfirmed: Bool = false

    // MARK: Step 4 – Activity Level
    var activityLevel: ActivityLevel = .moderate

    // MARK: Step 5 – HealthKit (actual request deferred to Phase 4)
    var healthKitRequested: Bool = false

    // MARK: Step 7 – Appearance & Language
    var appearance: AppearanceMode = .system
    var language: AppLanguage = .zhHans
    var unitSystem: UnitSystem = .metric

    // MARK: Derived
    var age: Int {
        Calendar.current.dateComponents([.year], from: birthDate, to: Date()).year ?? 0
    }

    init() {}

    init(profile: UserProfile?, plan: Plan?, latestWeight: WeightEntry?) {
        if let profile {
            nickname = profile.nickname
            gender = profile.gender
            birthDate = profile.birthDate
            heightCm = profile.heightCm
            activityLevel = profile.activityLevel
            unitSystem = profile.unitSystem
            appearance = profile.appearance
            language = profile.language
        }

        if let plan {
            duration = plan.duration
            targetWeightKg = plan.targetWeightKg
            weightKg = latestWeight?.weightKg ?? plan.startWeightKg
        } else if let latestWeight {
            weightKg = latestWeight.weightKg
            targetWeightKg = max(30, latestWeight.weightKg - 5)
        }
    }
}
