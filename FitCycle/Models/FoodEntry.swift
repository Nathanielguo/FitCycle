import Foundation
import SwiftData

@Model
final class FoodEntry {
    var id: UUID
    var date: Date
    var mealType: MealType
    var foodNameZh: String
    var foodNameEn: String
    var quantity: Double
    var unitLabel: String
    var kcal: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var source: EntrySource
    var sourceFoodId: String?

    init(
        id: UUID = UUID(),
        date: Date,
        mealType: MealType,
        foodNameZh: String,
        foodNameEn: String,
        quantity: Double = 1.0,
        unitLabel: String,
        kcal: Double,
        protein: Double,
        carbs: Double,
        fat: Double,
        source: EntrySource,
        sourceFoodId: String? = nil
    ) {
        self.id = id
        self.date = date
        self.mealType = mealType
        self.foodNameZh = foodNameZh
        self.foodNameEn = foodNameEn
        self.quantity = quantity
        self.unitLabel = unitLabel
        self.kcal = kcal
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.source = source
        self.sourceFoodId = sourceFoodId
    }

    var displayName: String {
        if FitCycleLocalization.prefersEnglish,
           !foodNameEn.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return FitCycleLocalization.foodNameLabel(foodNameEn)
        }
        return foodNameZh
    }

    var displayUnitLabel: String {
        FitCycleLocalization.foodUnitLabel(unitLabel)
    }
}
