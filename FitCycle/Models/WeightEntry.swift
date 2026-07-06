import Foundation
import SwiftData

@Model
final class WeightEntry {
    var id: UUID
    var date: Date
    var weightKg: Double
    var source: EntrySource

    init(id: UUID = UUID(), date: Date, weightKg: Double, source: EntrySource) {
        self.id = id
        self.date = date
        self.weightKg = weightKg
        self.source = source
    }
}
