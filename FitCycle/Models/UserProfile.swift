import Foundation
import SwiftData

@Model
final class UserProfile {
    var id: UUID
    var gender: Gender
    var birthDate: Date
    var heightCm: Double
    var activityLevel: ActivityLevel
    var unitSystem: UnitSystem
    var preferredWeightUnitRaw: String?
    var appearance: AppearanceMode
    var language: AppLanguage
    var createdAt: Date
    var nickname: String = ""

    var preferredWeightUnit: WeightDisplayUnit {
        get {
            WeightDisplayUnit(rawValue: preferredWeightUnitRaw ?? "") ?? .kilogram
        }
        set {
            preferredWeightUnitRaw = newValue.rawValue
        }
    }

    init(
        id: UUID = UUID(),
        gender: Gender,
        birthDate: Date,
        heightCm: Double,
        activityLevel: ActivityLevel,
        unitSystem: UnitSystem = .metric,
        preferredWeightUnit: WeightDisplayUnit = .kilogram,
        appearance: AppearanceMode = .system,
        language: AppLanguage = .zhHans,
        nickname: String = "",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.gender = gender
        self.birthDate = birthDate
        self.heightCm = heightCm
        self.activityLevel = activityLevel
        self.unitSystem = unitSystem
        self.preferredWeightUnitRaw = preferredWeightUnit.rawValue
        self.appearance = appearance
        self.language = language
        self.nickname = nickname
        self.createdAt = createdAt
    }
}
