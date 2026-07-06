import SwiftUI

struct RemindersSettingsView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FitCycleLayout.cardVerticalSpacing) {
                RemindersFormView()
                    .padding(.top, 8)
            }
            .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
            .padding(.bottom, 24)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(FitCycleLocalization.string("提醒设置"))
        .navigationBarTitleDisplayMode(.large)
        .onDisappear {
            Task { await NotificationService.shared.scheduleAllReminders() }
        }
    }
}
