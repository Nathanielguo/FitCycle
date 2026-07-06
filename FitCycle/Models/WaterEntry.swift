import Foundation
import SwiftData

@Model
final class WaterEntry {
    var id: UUID
    var date: Date
    var milliliters: Double
    var note: String
    var source: EntrySource

    init(
        id: UUID = UUID(),
        date: Date,
        milliliters: Double,
        note: String = FitCycleLocalization.string("饮水"),
        source: EntrySource = .manual
    ) {
        self.id = id
        self.date = date
        self.milliliters = milliliters
        self.note = note
        self.source = source
    }
}
