import Foundation
import SwiftData

@Model
final class ExerciseEntry {
    var id: UUID
    var date: Date
    var exerciseId: String?
    var exerciseNameZh: String
    var durationMinutes: Double
    var kcal: Double
    var source: EntrySource
    var healthKitUUID: UUID?

    init(
        id: UUID = UUID(),
        date: Date,
        exerciseId: String? = nil,
        exerciseNameZh: String,
        durationMinutes: Double,
        kcal: Double,
        source: EntrySource,
        healthKitUUID: UUID? = nil
    ) {
        self.id = id
        self.date = date
        self.exerciseId = exerciseId
        self.exerciseNameZh = exerciseNameZh
        self.durationMinutes = durationMinutes
        self.kcal = kcal
        self.source = source
        self.healthKitUUID = healthKitUUID
    }

    var displayName: String {
        guard FitCycleLocalization.prefersEnglish,
              let exerciseId,
              let name = ExerciseDatabaseService.shared.exerciseItem(byId: exerciseId)?.nameEn,
              !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return FitCycleLocalization.prefersEnglish ? FitCycleLocalization.string(exerciseNameZh) : exerciseNameZh
        }
        return name
    }
}
