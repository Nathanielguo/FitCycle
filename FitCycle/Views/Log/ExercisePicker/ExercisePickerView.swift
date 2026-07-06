import SwiftUI
import SwiftData

struct ExercisePickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \WeightEntry.date, order: .reverse) private var weightEntries: [WeightEntry]
    @Query private var allPlans: [Plan]

    let date: Date

    @State private var searchText = ""

    private var activePlan: Plan? {
        allPlans.first(where: { $0.status == .active })
    }

    private var currentWeightKg: Double {
        UserDataService.currentWeightKg(weightEntries: weightEntries, plan: activePlan)
    }

    private var searchResults: [ExerciseItem] {
        ExerciseDatabaseService.shared.search(query: searchText)
    }

    private var categories: [(key: String, label: String)] {
        ExerciseDatabaseService.shared.categories()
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
            .navigationTitle(FitCycleLocalization.string("选择运动"))
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: FitCycleLocalization.string("搜索运动"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(FitCycleLocalization.string("取消")) { dismiss() }
                }
            }
        }
    }

    @ViewBuilder
    private var browseContent: some View {
        ForEach(categories, id: \.key) { cat in
            VStack(alignment: .leading, spacing: 12) {
                Label(cat.label, systemImage: categorySymbol(for: cat.key))
                    .font(.headline)
                    .foregroundStyle(Color("BurnColor"))

                VStack(spacing: 0) {
                ForEach(ExerciseDatabaseService.shared.exercises(in: cat.key)) { exercise in
                    NavigationLink(destination: ExerciseDurationView(
                        exercise: exercise,
                        weightKg: currentWeightKg,
                        date: date
                    )) {
                        ExerciseRowView(exercise: exercise, weightKg: currentWeightKg)
                    }
                    .buttonStyle(.plain)

                    if exercise.id != ExerciseDatabaseService.shared.exercises(in: cat.key).last?.id {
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

    @ViewBuilder
    private var searchContent: some View {
        if searchResults.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Label(FitCycleLocalization.string("没有结果"), systemImage: "magnifyingglass")
                    .font(.headline)
                Text(String(format: FitCycleLocalization.string("未找到 %@"), searchText))
                    .foregroundStyle(.secondary)
            }
            .padding(FitCycleLayout.cardPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fitCycleCard()
        } else {
            VStack(alignment: .leading, spacing: 12) {
                Text(String(format: FitCycleLocalization.string("%lld 个结果"), searchResults.count))
                    .font(.headline)

                VStack(spacing: 0) {
                ForEach(searchResults) { exercise in
                    NavigationLink(destination: ExerciseDurationView(
                        exercise: exercise,
                        weightKg: currentWeightKg,
                        date: date
                    )) {
                        ExerciseRowView(exercise: exercise, weightKg: currentWeightKg)
                    }
                    .buttonStyle(.plain)

                    if exercise.id != searchResults.last?.id {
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

    private func categorySymbol(for key: String) -> String {
        switch key {
        case "cardio": return "figure.run"
        case "strength": return "dumbbell.fill"
        case "sports": return "sportscourt.fill"
        case "daily": return "figure.walk"
        case "mindbody": return "figure.mind.and.body"
        default: return "flame.fill"
        }
    }
}

struct ExerciseRowView: View {
    let exercise: ExerciseItem
    let weightKg: Double

    private var kcalPerHour: Int {
        Int(exercise.met * weightKg)
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: exercise.symbol)
                .font(.title3)
                .foregroundStyle(Color("BurnColor"))
                .frame(width: 32, height: 36)
                .background(Color("BurnColor").opacity(0.12), in: RoundedRectangle(cornerRadius: FitCycleLayout.insetPanelRadius, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(exercise.displayName)
                    .font(.body.weight(.medium))
                Text("MET \(String(format: "%.1f", exercise.met))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(String(format: FitCycleLocalization.string("约%lld 千卡/时"), kcalPerHour))
                .font(.caption)
                .foregroundStyle(Color("BurnColor"))
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }
}
