import Foundation
import SwiftData

@Model
final class CustomFood {
    var id: UUID
    var nameZh: String
    var nameEn: String
    var unitLabel: String
    var kcalPerUnit: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var createdAt: Date

    init(
        id: UUID = UUID(),
        nameZh: String,
        nameEn: String,
        unitLabel: String,
        kcalPerUnit: Double,
        protein: Double,
        carbs: Double,
        fat: Double,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.nameZh = nameZh
        self.nameEn = nameEn
        self.unitLabel = unitLabel
        self.kcalPerUnit = kcalPerUnit
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.createdAt = createdAt
    }
}
