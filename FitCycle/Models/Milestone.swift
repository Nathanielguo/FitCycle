import Foundation
import SwiftData

@Model
final class Milestone {
    var id: UUID
    var planId: UUID
    var type: MilestoneType
    var achievedAt: Date

    init(id: UUID = UUID(), planId: UUID, type: MilestoneType, achievedAt: Date = Date()) {
        self.id = id
        self.planId = planId
        self.type = type
        self.achievedAt = achievedAt
    }
}
