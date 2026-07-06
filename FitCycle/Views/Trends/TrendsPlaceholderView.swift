import SwiftUI

struct TrendsPlaceholderView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                FitCycleInsightEmptyState(
                    systemImage: "chart.xyaxis.line",
                    title: "trends.empty.title",
                    message: "trends.empty.overall.message",
                    tint: Color("TrendBlueColor")
                )
                .padding(FitCycleLayout.cardPadding)
                .fitCycleCard()
                .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
                .padding(.vertical, FitCycleLayout.pageVerticalPadding)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(FitCycleLocalization.string("趋势"))
            .navigationBarTitleDisplayMode(.large)
        }
    }
}
