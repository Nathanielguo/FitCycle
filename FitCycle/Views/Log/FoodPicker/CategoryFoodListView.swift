import SwiftUI

struct CategoryFoodListView: View {
    let categoryKey: String
    let categoryLabel: String
    let mealType: MealType
    let date: Date

    private var foods: [FoodItem] {
        FoodDatabaseService.shared.foods(in: categoryKey)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: FitCycleLayout.cardVerticalSpacing) {
                VStack(alignment: .leading, spacing: 12) {
                    Label(categoryLabel, systemImage: FoodDatabaseService.shared.categoryIcon(for: categoryKey))
                        .font(.headline)
                        .foregroundStyle(Color("IntakeColor"))

                    VStack(spacing: 0) {
                        ForEach(foods) { food in
                            NavigationLink(destination: PortionAdjustView(source: .builtin(food), mealType: mealType, date: date)) {
                                FoodItemRow(food: food)
                            }
                            .buttonStyle(.plain)

                            if food.id != foods.last?.id {
                                Divider().padding(.leading, 44)
                            }
                        }
                    }
                }
                .padding(FitCycleLayout.cardPadding)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fitCycleCard()
            }
            .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
            .padding(.top, FitCycleLayout.pageVerticalPadding)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        .background(Color(.systemGroupedBackground))
        .navigationTitle(categoryLabel)
        .navigationBarTitleDisplayMode(.large)
    }
}

struct FoodItemRow: View {
    let food: FoodItem
    var tint: Color = Color("IntakeColor")
    var symbol: String = "fork.knife.circle.fill"

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(tint)
                .frame(width: 32, height: 36)
                .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: FitCycleLayout.insetPanelRadius, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(food.displayName)
                    .font(.body.weight(.medium))
                    .lineLimit(1)
                    .truncationMode(.tail)
                Text(food.displayUnitLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(String(format: FitCycleLocalization.string("%lld 千卡"), Int(food.kcal)))
                .font(.callout.weight(.semibold))
                .foregroundStyle(tint)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }
}
