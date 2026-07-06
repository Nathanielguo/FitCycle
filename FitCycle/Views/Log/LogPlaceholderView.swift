import SwiftUI

struct LogPlaceholderView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                FitCycleInsightEmptyState(
                    systemImage: "plus.circle.fill",
                    title: "log.placeholder.title",
                    message: "log.placeholder.message",
                    tint: Color("IntakeColor")
                )
                .padding(FitCycleLayout.cardPadding)
                .fitCycleCard()
                .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
                .padding(.vertical, FitCycleLayout.pageVerticalPadding)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(FitCycleLocalization.string("记录"))
            .navigationBarTitleDisplayMode(.large)
        }
    }
}
