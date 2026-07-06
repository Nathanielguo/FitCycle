import Foundation

struct FoodItem: Codable, Identifiable, Hashable {
    let id: String
    let nameZh: String
    let nameEn: String
    let category: String
    let unitZh: String
    let kcal: Double
    let protein: Double
    let carbs: Double
    let fat: Double

    enum CodingKeys: String, CodingKey {
        case id
        case nameZh = "name_zh"
        case nameEn = "name_en"
        case category
        case unitZh = "unit_zh"
        case kcal, protein, carbs, fat
    }

    var displayName: String {
        if FitCycleLocalization.prefersEnglish,
           !nameEn.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return FitCycleLocalization.foodNameLabel(nameEn)
        }
        return nameZh
    }

    var displayUnitLabel: String {
        FitCycleLocalization.foodUnitLabel(unitZh)
    }
}

struct DrinkCategory: Identifiable, Hashable {
    let key: String
    let label: String
    let symbol: String

    var id: String { key }
}

private struct FoodsDatabase: Codable {
    let categories: [String: String]
    let foods: [FoodItem]
}

final class FoodDatabaseService {
    static let shared = FoodDatabaseService()

    private let allItems: [FoodItem]
    private let categoryMap: [String: String]

    private static let categoryOrder = [
        "staple", "homestyle", "protein", "trendy", "hotpot",
        "bbq", "snack_night", "drink", "fruit", "snack", "fastfood"
    ]

    private init() {
        guard let url = Bundle.main.url(forResource: "foods", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(FoodsDatabase.self, from: data) else {
            allItems = []
            categoryMap = [:]
            return
        }
        allItems = decoded.foods
        categoryMap = decoded.categories
    }

    func allFoods() -> [FoodItem] { allItems }

    func foods(in category: String) -> [FoodItem] {
        allItems.filter { $0.category == category }
    }

    func drinkItems() -> [FoodItem] {
        foods(in: "drink")
    }

    func drinkCategories() -> [DrinkCategory] {
        [
            DrinkCategory(key: "coffee_tea", label: FitCycleLocalization.string("咖啡茶饮"), symbol: "cup.and.saucer.fill"),
            DrinkCategory(key: "milk_soy", label: FitCycleLocalization.string("乳品豆饮"), symbol: "takeoutbag.and.cup.and.straw.fill"),
            DrinkCategory(key: "juice_sports", label: FitCycleLocalization.string("果汁与功能饮料"), symbol: "waterbottle.fill"),
            DrinkCategory(key: "sweet_drinks", label: FitCycleLocalization.string("奶茶甜饮"), symbol: "bubble.left.and.bubble.right.fill"),
            DrinkCategory(key: "water_zero", label: FitCycleLocalization.string("无糖与低热量"), symbol: "drop.fill")
        ]
    }

    func drinks(in drinkCategory: String) -> [FoodItem] {
        drinkItems().filter { drinkSubcategory(for: $0) == drinkCategory }
    }

    func drinkSubcategory(for item: FoodItem) -> String {
        let name = item.nameZh
        if item.kcal <= 20 ||
            name.contains("无糖") ||
            name.contains("气泡水") ||
            name.contains("美式") ||
            name.contains("冷萃") ||
            name.contains("手冲") ||
            name.contains("浓缩") {
            return "water_zero"
        }
        if name.contains("咖啡") ||
            name.contains("茶") ||
            name.contains("拿铁") ||
            name.contains("摩卡") ||
            name.contains("澳白") ||
            name.contains("馥芮白") ||
            name.contains("卡布奇诺") {
            return "coffee_tea"
        }
        if name.contains("奶") ||
            name.contains("酸奶") ||
            name.contains("豆浆") ||
            name.contains("乳") ||
            name.contains("养乐多") ||
            name.contains("益力多") {
            return "milk_soy"
        }
        if name.contains("汁") ||
            name.contains("椰子水") ||
            name.contains("运动饮料") ||
            name.contains("功能饮料") ||
            name.contains("红牛") {
            return "juice_sports"
        }
        return "sweet_drinks"
    }

    func search(query: String) -> [FoodItem] {
        guard !query.isEmpty else { return [] }
        let q = query.lowercased()
        return allItems.filter {
            $0.nameZh.lowercased().contains(q) || $0.nameEn.lowercased().contains(q)
        }
    }

    func categories() -> [(key: String, label: String)] {
        Self.categoryOrder.compactMap { key in
            guard key != "drink" else { return nil }
            guard let label = categoryMap[key] else { return nil }
            return (key: key, label: localizedCategoryLabel(for: key, fallback: label))
        }
    }

    private func localizedCategoryLabel(for key: String, fallback: String) -> String {
        let localizationKey: String
        switch key {
        case "staple": localizationKey = "food.category.staple"
        case "homestyle": localizationKey = "food.category.homestyle"
        case "protein": localizationKey = "food.category.protein"
        case "trendy": localizationKey = "food.category.trendy"
        case "hotpot": localizationKey = "food.category.hotpot"
        case "bbq": localizationKey = "food.category.bbq"
        case "snack_night": localizationKey = "food.category.snack_night"
        case "fruit": localizationKey = "food.category.fruit"
        case "snack": localizationKey = "food.category.snack"
        case "fastfood": localizationKey = "food.category.fastfood"
        default: return fallback
        }
        return FitCycleLocalization.string(localizationKey)
    }

    func foodItem(byId id: String) -> FoodItem? {
        allItems.first { $0.id == id }
    }

    func displayName(matchingChineseName nameZh: String) -> String? {
        allItems.first { $0.nameZh == nameZh }?.displayName
    }

    func categoryIcon(for key: String) -> String {
        switch key {
        case "staple":      return "fork.knife.circle.fill"
        case "homestyle":   return "fork.knife"
        case "protein":     return "fish.fill"
        case "trendy":      return "sparkles"
        case "hotpot":      return "flame.fill"
        case "bbq":         return "flame"
        case "snack_night": return "moon.stars.fill"
        case "drink":       return "cup.and.saucer.fill"
        case "fruit":       return "leaf.fill"
        case "snack":       return "bag.fill"
        case "fastfood":    return "bag.badge.plus"
        default:            return "square.grid.2x2.fill"
        }
    }
}
