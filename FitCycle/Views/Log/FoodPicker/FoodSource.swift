import Foundation

enum FoodSource {
    case builtin(FoodItem)
    case custom(CustomFood)

    var nameZh: String {
        switch self {
        case .builtin(let f): return f.nameZh
        case .custom(let c):  return c.nameZh
        }
    }

    var nameEn: String {
        switch self {
        case .builtin(let f): return f.nameEn
        case .custom(let c):  return c.nameEn
        }
    }

    var displayName: String {
        if FitCycleLocalization.prefersEnglish,
           !nameEn.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return FitCycleLocalization.foodNameLabel(nameEn)
        }
        return nameZh
    }

    var unitLabel: String {
        switch self {
        case .builtin(let f): return f.unitZh
        case .custom(let c):  return c.unitLabel
        }
    }

    var displayUnitLabel: String {
        switch self {
        case .builtin(let f): return f.displayUnitLabel
        case .custom(let c):  return c.unitLabel
        }
    }

    var kcalPerUnit: Double {
        switch self {
        case .builtin(let f): return f.kcal
        case .custom(let c):  return c.kcalPerUnit
        }
    }

    var protein: Double {
        switch self {
        case .builtin(let f): return f.protein
        case .custom(let c):  return c.protein
        }
    }

    var carbs: Double {
        switch self {
        case .builtin(let f): return f.carbs
        case .custom(let c):  return c.carbs
        }
    }

    var fat: Double {
        switch self {
        case .builtin(let f): return f.fat
        case .custom(let c):  return c.fat
        }
    }

    var entrySource: EntrySource {
        switch self {
        case .builtin: return .builtin
        case .custom:  return .custom
        }
    }

    var sourceFoodId: String {
        switch self {
        case .builtin(let f): return f.id
        case .custom(let c):  return c.id.uuidString
        }
    }

    var isBuiltinDrink: Bool {
        switch self {
        case .builtin(let food):
            return food.category == "drink"
        case .custom:
            return false
        }
    }

    func waterMilliliters(quantity: Double, syncsWater: Bool? = nil) -> Double? {
        let shouldSyncWater = syncsWater ?? isBuiltinDrink
        guard shouldSyncWater else { return nil }
        guard let millilitersPerUnit = Self.milliliters(from: unitLabel) else { return nil }
        return millilitersPerUnit * quantity
    }

    private static func milliliters(from unitLabel: String) -> Double? {
        let pattern = #"(\d+(?:\.\d+)?)\s*(?:ml|mL|ML|毫升)"#
        if let regex = try? NSRegularExpression(pattern: pattern),
           let match = regex.firstMatch(in: unitLabel, range: NSRange(unitLabel.startIndex..., in: unitLabel)),
           let range = Range(match.range(at: 1), in: unitLabel),
           let value = Double(unitLabel[range]) {
            return value
        }

        if unitLabel.contains("小杯") { return 350 }
        if unitLabel.contains("中杯") { return 500 }
        if unitLabel.contains("大杯") { return 700 }
        if unitLabel.contains("瓶") { return 500 }
        if unitLabel.contains("罐") { return 330 }
        if unitLabel.contains("盒") { return 250 }
        if unitLabel.contains("碗") { return 300 }
        if unitLabel.contains("杯") { return 300 }
        return nil
    }
}
