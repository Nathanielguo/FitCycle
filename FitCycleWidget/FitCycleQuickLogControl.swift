import AppIntents
import SwiftUI
import WidgetKit

struct FitCycleOpenQuickLogIntent: AppIntent {
    static let title: LocalizedStringResource = "control.quickLog.intentTitle"
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        FitCycleWidgetRouteStore.save(.quickLog)
        return .result()
    }
}

struct FitCycleQuickLogControl: ControlWidget {
    static let kind = "FitCycleQuickLogControl"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind) {
            ControlWidgetButton(action: FitCycleOpenQuickLogIntent()) {
                Label("control.quickLog.title", systemImage: "plus.circle.fill")
                    .tint(Color("IntakeColor"))
            }
        }
        .displayName("control.quickLog.displayName")
        .description("control.quickLog.description")
    }
}
