import Foundation
import SwiftData

@Model
final class Plan {
    var id: UUID
    var startDate: Date
    var duration: PlanDuration
    var startWeightKg: Double
    var targetWeightKg: Double
    var status: PlanStatus
    var cheatDayEnabled: Bool
    var cheatDayWeekday: Int?
    var intermittentFastingMode: IFMode?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        startDate: Date,
        duration: PlanDuration,
        startWeightKg: Double,
        targetWeightKg: Double,
        status: PlanStatus = .active,
        cheatDayEnabled: Bool = false,
        cheatDayWeekday: Int? = nil,
        intermittentFastingMode: IFMode? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.startDate = startDate
        self.duration = duration
        self.startWeightKg = startWeightKg
        self.targetWeightKg = targetWeightKg
        self.status = status
        self.cheatDayEnabled = cheatDayEnabled
        self.cheatDayWeekday = cheatDayWeekday
        self.intermittentFastingMode = intermittentFastingMode
        self.createdAt = createdAt
    }
}
