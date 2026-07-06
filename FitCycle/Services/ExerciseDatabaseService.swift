import Foundation

struct ExerciseItem: Codable, Identifiable, Hashable {
    let id: String
    let nameZh: String
    let nameEn: String
    let category: String
    let met: Double
    let symbol: String

    enum CodingKeys: String, CodingKey {
        case id
        case nameZh = "name_zh"
        case nameEn = "name_en"
        case category, met, symbol
    }

    var displayName: String {
        if FitCycleLocalization.prefersEnglish,
           !nameEn.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return nameEn
        }
        return nameZh
    }
}

private struct ExercisesDatabase: Codable {
    let exercises: [ExerciseItem]
}

final class ExerciseDatabaseService {
    static let shared = ExerciseDatabaseService()

    private let allItems: [ExerciseItem]

    private static let categoryOrder = ["cardio", "strength", "sports", "mindbody", "daily"]
    private static let categoryLabels: [String: String] = [
        "cardio":   "有氧",
        "strength": "力量",
        "sports":   "球类",
        "mindbody": "身心",
        "daily":    "日常"
    ]

    private init() {
        guard let url = Bundle.main.url(forResource: "exercises", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(ExercisesDatabase.self, from: data) else {
            allItems = []
            return
        }
        allItems = decoded.exercises
    }

    func allExercises() -> [ExerciseItem] { allItems }

    func exercises(in category: String) -> [ExerciseItem] {
        allItems.filter { $0.category == category }
    }

    func search(query: String) -> [ExerciseItem] {
        guard !query.isEmpty else { return [] }
        let q = query.lowercased()
        return allItems.filter {
            $0.nameZh.lowercased().contains(q) || $0.nameEn.lowercased().contains(q)
        }
    }

    func categories() -> [(key: String, label: String)] {
        Self.categoryOrder.compactMap { key in
            guard let label = Self.categoryLabels[key] else { return nil }
            return (key: key, label: FitCycleLocalization.string(label))
        }
    }

    func exerciseItem(byId id: String) -> ExerciseItem? {
        allItems.first { $0.id == id }
    }
}
