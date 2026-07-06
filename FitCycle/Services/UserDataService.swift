import Foundation

struct UserDataService {

    /// Resolves current body weight: latest WeightEntry → Plan startWeight → 65 kg default.
    static func currentWeightKg(weightEntries: [WeightEntry], plan: Plan?) -> Double {
        if let latest = weightEntries.sorted(by: { $0.date > $1.date }).first {
            return latest.weightKg
        }
        if let plan = plan {
            return plan.startWeightKg
        }
        return 65.0
    }
}
