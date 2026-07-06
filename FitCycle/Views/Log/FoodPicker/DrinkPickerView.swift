import SwiftUI

struct DrinkPickerView: View {
    let mealType: MealType
    let date: Date

    private let categories = FoodDatabaseService.shared.drinkCategories()

    @State private var searchText = ""
    @State private var showAddCustomDrink = false
    @State private var searchResults: [FoodItem] = []

    var body: some View {
        ScrollView {
            VStack(spacing: FitCycleLayout.cardVerticalSpacing) {
                if searchText.isEmpty {
                    browseContent
                } else {
                    searchContent
                }
            }
            .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
            .padding(.top, FitCycleLayout.pageVerticalPadding)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        .background(Color(.systemGroupedBackground))
        .navigationTitle(FitCycleLocalization.string("选择饮品"))
        .navigationBarTitleDisplayMode(.large)
        .searchable(text: $searchText, prompt: FitCycleLocalization.string("搜索饮品"))
        .sheet(isPresented: $showAddCustomDrink) {
            AddCustomFoodView(
                mealType: mealType,
                date: date,
                prefilledName: searchText,
                defaultUnitLabel: FitCycleLocalization.prefersEnglish ? "1 cup (about 300 ml)" : "1杯(约300ml)",
                syncsWater: true
            )
        }
        .task(id: searchText) {
            guard !searchText.isEmpty else { searchResults = []; return }
            try? await Task.sleep(for: .milliseconds(150))
            guard !Task.isCancelled else { return }
            let query = searchText.lowercased()
            searchResults = FoodDatabaseService.shared.drinkItems().filter {
                $0.nameZh.lowercased().contains(query) || $0.nameEn.lowercased().contains(query)
            }
        }
    }

    @ViewBuilder
    private var browseContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(FitCycleLocalization.string("选择饮品"), systemImage: "cup.and.saucer.fill")
                .font(.headline)
                .foregroundStyle(Color("BMIColor"))

            VStack(spacing: 0) {
                ForEach(categories) { category in
                    NavigationLink {
                        DrinkCategoryListView(category: category, mealType: mealType, date: date)
                    } label: {
                        DrinkCategoryRow(category: category)
                    }
                    .buttonStyle(.plain)

                    if category.id != categories.last?.id {
                        Divider().padding(.leading, 44)
                    }
                }
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()

        Button {
            showAddCustomDrink = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "plus.circle.fill")
                    .font(.title3)
                Text(FitCycleLocalization.string("找不到？添加自定义饮品"))
                    .font(.headline)
                Spacer()
            }
            .foregroundStyle(Color("BMIColor"))
            .padding(FitCycleLayout.cardPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fitCycleCard()
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var searchContent: some View {
        if searchResults.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Label(FitCycleLocalization.string("没有结果"), systemImage: "magnifyingglass")
                    .font(.headline)
                Text(String(format: FitCycleLocalization.string("未找到 %@"), searchText))
                    .foregroundStyle(.secondary)
                Button {
                    showAddCustomDrink = true
                } label: {
                    Label(FitCycleLocalization.string("添加自定义饮品"), systemImage: "plus.circle")
                }
                .foregroundStyle(Color("BMIColor"))
            }
            .padding(FitCycleLayout.cardPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fitCycleCard()
        } else {
            VStack(alignment: .leading, spacing: 12) {
                Text(String(format: FitCycleLocalization.string("%lld 个结果"), searchResults.count))
                    .font(.headline)

                VStack(spacing: 0) {
                    ForEach(searchResults) { drink in
                        NavigationLink(destination: PortionAdjustView(source: .builtin(drink), mealType: mealType, date: date, syncsWater: true)) {
                            FoodItemRow(food: drink, tint: Color("BMIColor"), symbol: symbol(for: drink))
                        }
                        .buttonStyle(.plain)

                        if drink.id != searchResults.last?.id {
                            Divider().padding(.leading, 44)
                        }
                    }
                }
            }
            .padding(FitCycleLayout.cardPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fitCycleCard()
        }
    }

    private func symbol(for drink: FoodItem) -> String {
        categories.first {
            FoodDatabaseService.shared.drinks(in: $0.key).contains(drink)
        }?.symbol ?? "cup.and.saucer.fill"
    }
}

private struct DrinkCategoryListView: View {
    let category: DrinkCategory
    let mealType: MealType
    let date: Date

    private var drinks: [FoodItem] {
        FoodDatabaseService.shared.drinks(in: category.key)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: FitCycleLayout.cardVerticalSpacing) {
                VStack(alignment: .leading, spacing: 12) {
                    Label(category.label, systemImage: category.symbol)
                        .font(.headline)
                        .foregroundStyle(Color("BMIColor"))

                    VStack(spacing: 0) {
                        ForEach(drinks) { drink in
                            NavigationLink(destination: PortionAdjustView(source: .builtin(drink), mealType: mealType, date: date, syncsWater: true)) {
                                FoodItemRow(food: drink, tint: Color("BMIColor"), symbol: category.symbol)
                            }
                            .buttonStyle(.plain)

                            if drink.id != drinks.last?.id {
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
        .navigationTitle(category.label)
        .navigationBarTitleDisplayMode(.large)
    }
}

private struct DrinkCategoryRow: View {
    let category: DrinkCategory

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: category.symbol)
                .font(.title3)
                .foregroundStyle(Color("BMIColor"))
                .frame(width: 32, height: 36)
                .background(Color("BMIColor").opacity(0.12), in: RoundedRectangle(cornerRadius: FitCycleLayout.insetPanelRadius, style: .continuous))
            Text(category.label)
                .font(.body.weight(.medium))
            Spacer()
            Text("\(FoodDatabaseService.shared.drinks(in: category.key).count)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }
}
