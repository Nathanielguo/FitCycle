import Foundation

struct UsageStatsService {

    static func recentEntries(from entries: [FoodEntry], limit: Int = 10) -> [FoodEntry] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -14, to: Date()) ?? Date()
        let recent = entries.filter { $0.date >= cutoff }

        var seen = Set<String>()
        var deduped: [FoodEntry] = []
        for entry in recent.sorted(by: { $0.date > $1.date }) {
            let key = entry.sourceFoodId ?? entry.foodNameZh
            if !seen.contains(key) {
                seen.insert(key)
                deduped.append(entry)
            }
        }
        return Array(deduped.prefix(limit))
    }

    static func frequentBuiltinFoodIds(from entries: [FoodEntry]) -> Set<String> {
        let cutoff = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
        let recent = entries.filter { $0.date >= cutoff && $0.source == .builtin }

        var counts: [String: Int] = [:]
        for entry in recent {
            guard let id = entry.sourceFoodId else { continue }
            counts[id, default: 0] += 1
        }
        return Set(counts.filter { $0.value >= 3 }.keys)
    }
}
