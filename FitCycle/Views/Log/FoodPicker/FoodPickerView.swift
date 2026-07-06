import SwiftUI
import SwiftData

struct FoodPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var allEntries: [FoodEntry]
    @Query private var customFoods: [CustomFood]

    let mealType: MealType
    let date: Date

    @State private var searchText = ""
    @State private var showAddCustomFood = false
    @State private var searchResults: [FoodItem] = []

    private var recentEntries: [FoodEntry] {
        UsageStatsService.recentEntries(from: allEntries)
    }

    private var favoriteFoods: [FoodSource] {
        let frequentIds = UsageStatsService.frequentBuiltinFoodIds(from: allEntries)
        let db = FoodDatabaseService.shared
        let builtins = frequentIds.compactMap { db.foodItem(byId: $0) }.map { FoodSource.builtin($0) }
        let customs = customFoods.map { FoodSource.custom($0) }
        return customs + builtins
    }

    private var categories: [(key: String, label: String)] {
        FoodDatabaseService.shared.categories()
    }

    var body: some View {
        NavigationStack {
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
            .navigationTitle(FitCycleLocalization.string("选择食物"))
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: FitCycleLocalization.string("搜索食物"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(FitCycleLocalization.string("取消")) { dismiss() }
                }
            }
            .sheet(isPresented: $showAddCustomFood) {
                AddCustomFoodView(mealType: mealType, date: date, prefilledName: searchText)
            }
            .task(id: searchText) {
                guard !searchText.isEmpty else { searchResults = []; return }
                try? await Task.sleep(for: .milliseconds(150))
                guard !Task.isCancelled else { return }
                searchResults = FoodDatabaseService.shared.search(query: searchText)
            }
        }
    }

    @ViewBuilder
    private var browseContent: some View {
        if !recentEntries.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Label(FitCycleLocalization.string("最近使用"), systemImage: "clock.fill")
                    .font(.headline)
                    .foregroundStyle(Color("IntakeColor"))

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(recentEntries, id: \.id) { entry in
                            if let src = foodSource(for: entry) {
                                NavigationLink(destination: PortionAdjustView(source: src, mealType: mealType, date: date)) {
                                    RecentChip(entry: entry)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .padding(FitCycleLayout.cardPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fitCycleCard()
        }

        if !favoriteFoods.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Label(FitCycleLocalization.string("我的常吃"), systemImage: "star.fill")
                    .font(.headline)
                    .foregroundStyle(Color("IntakeColor"))

                VStack(spacing: 0) {
                ForEach(Array(favoriteFoods.enumerated()), id: \.offset) { _, src in
                    NavigationLink(destination: PortionAdjustView(source: src, mealType: mealType, date: date)) {
                        FavoriteFoodRow(source: src)
                    }
                    .buttonStyle(.plain)

                    if src.sourceFoodId != favoriteFoods.last?.sourceFoodId {
                        Divider().padding(.leading, 44)
                    }
                }
                }
            }
            .padding(FitCycleLayout.cardPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fitCycleCard()
        }

        VStack(alignment: .leading, spacing: 12) {
            Label(FitCycleLocalization.string("分类浏览"), systemImage: "square.grid.2x2.fill")
                .font(.headline)
                .foregroundStyle(Color("IntakeColor"))

            VStack(spacing: 0) {
            ForEach(categories, id: \.key) { cat in
                NavigationLink(destination: CategoryFoodListView(
                    categoryKey: cat.key,
                    categoryLabel: cat.label,
                    mealType: mealType,
                    date: date
                )) {
                    FoodCategoryRow(category: cat)
                }
                .buttonStyle(.plain)

                if cat.key != categories.last?.key {
                    Divider().padding(.leading, 44)
                }
            }
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()

        Button {
            showAddCustomFood = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "plus.circle.fill")
                    .font(.title3)
                Text(FitCycleLocalization.string("找不到？添加自定义食物"))
                    .font(.headline)
                Spacer()
            }
            .foregroundStyle(Color("IntakeColor"))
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
                    showAddCustomFood = true
                } label: {
                    Label(FitCycleLocalization.string("添加自定义食物"), systemImage: "plus.circle")
                }
                .foregroundStyle(Color("IntakeColor"))
            }
            .padding(FitCycleLayout.cardPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fitCycleCard()
        } else {
            VStack(alignment: .leading, spacing: 12) {
                Text(String(format: FitCycleLocalization.string("%lld 个结果"), searchResults.count))
                    .font(.headline)

                VStack(spacing: 0) {
                ForEach(searchResults) { food in
                    NavigationLink(destination: PortionAdjustView(source: .builtin(food), mealType: mealType, date: date)) {
                        FoodItemRow(food: food)
                    }
                    .buttonStyle(.plain)

                    if food.id != searchResults.last?.id {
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

    private func foodSource(for entry: FoodEntry) -> FoodSource? {
        switch entry.source {
        case .builtin:
            guard let id = entry.sourceFoodId,
                  let item = FoodDatabaseService.shared.foodItem(byId: id) else { return nil }
            return .builtin(item)
        case .custom:
            guard let id = entry.sourceFoodId,
                  let uuid = UUID(uuidString: id),
                  let food = customFoods.first(where: { $0.id == uuid }) else { return nil }
            return .custom(food)
        default:
            return nil
        }
    }
}

private struct RecentChip: View {
    let entry: FoodEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(entry.displayName)
                .font(.subheadline.weight(.medium))
                .lineLimit(1)
            Text(String(format: FitCycleLocalization.string("%lld 千卡"), Int(entry.kcal / entry.quantity)))
                .font(.caption)
                .foregroundStyle(Color("IntakeColor"))
        }
        .frame(width: 128, alignment: .leading)
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Color(.separator), lineWidth: 0.5)
        )
    }
}

private struct FavoriteFoodRow: View {
    let source: FoodSource

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "fork.knife.circle.fill")
                .font(.title3)
                .foregroundStyle(Color("IntakeColor"))
                .frame(width: 32, height: 36)
                .background(Color("IntakeColor").opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(source.displayName)
                    .font(.body.weight(.medium))
                    .lineLimit(1)
                    .truncationMode(.tail)
                Text(source.displayUnitLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(String(format: FitCycleLocalization.string("%lld 千卡"), Int(source.kcalPerUnit)))
                .font(.callout.weight(.semibold))
                .foregroundStyle(Color("IntakeColor"))
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }
}

private struct FoodCategoryRow: View {
    let category: (key: String, label: String)

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: FoodDatabaseService.shared.categoryIcon(for: category.key))
                .font(.title3)
                .foregroundStyle(Color("IntakeColor"))
                .frame(width: 32, height: 36)
                .background(Color("IntakeColor").opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            Text(category.label)
                .font(.body.weight(.medium))
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }
}
