import SwiftUI

struct TodayPlaceholderView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                FitCycleInsightEmptyState(
                    systemImage: "house.fill",
                    title: "today.placeholder.title",
                    message: "today.placeholder.message",
                    tint: Color("IntakeColor")
                )
                .padding(FitCycleLayout.cardPadding)
                .fitCycleCard()
                .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
                .padding(.vertical, FitCycleLayout.pageVerticalPadding)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(FitCycleLocalization.string("今日"))
            .navigationBarTitleDisplayMode(.large)
        }
    }
}
