import SwiftUI

struct ExerciseLogPlaceholderView: View {
    var body: some View {
        ScrollView {
            FitCycleInsightEmptyState(
                systemImage: "figure.run.circle.fill",
                title: "log.exercise.placeholder.title",
                message: "log.exercise.placeholder.message",
                tint: Color("BurnColor")
            )
            .padding(FitCycleLayout.cardPadding)
            .fitCycleCard()
            .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
            .padding(.vertical, FitCycleLayout.pageVerticalPadding)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(FitCycleLocalization.string("运动记录"))
        .navigationBarTitleDisplayMode(.large)
    }
}
