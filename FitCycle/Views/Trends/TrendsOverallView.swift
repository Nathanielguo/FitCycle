import SwiftUI

// MARK: - Overall View Container

struct TrendsOverallView: View {
    let plans:       [Plan]
    let profile:     UserProfile?
    let allWeights:  [WeightEntry]
    let allExercise: [ExerciseEntry]
    let allFood:     [FoodEntry]
    let computedTDEE: Double

    @State private var isEditingDashboard = false
    @State private var draftOrder: [String] = []
    @State private var draftRemoved: Set<String> = []

    private var defaultOrder: [String] { dashboardItems.map(\.id) }

    private var dashboardItems: [TrendDashboardItem] {
        [
            .init(id: "companion", title: "陪伴天数", systemImage: "calendar.badge.clock", tint: Color("CompanionColor")),
            .init(id: "journey", title: "减重旅程", systemImage: "trophy.fill", tint: Color("MilestoneColor")),
            .init(id: "bmi", title: "长期 BMI", systemImage: "person.text.rectangle.fill", tint: Color("BMIColor")),
            .init(id: "deficit", title: "累计热量缺口", systemImage: "flame.fill", tint: Color("BurnColor")),
            .init(id: "milestone", title: "下个体重里程碑", systemImage: "flag.fill", tint: Color("WeightColor")),
            .init(id: "streak", title: "最长连续记录", systemImage: "bolt.heart.fill", tint: Color("IntakeColor")),
            .init(id: "nutrition", title: "长期饮食结构", systemImage: "chart.pie.fill", tint: Color("TrendTealColor")),
            .init(id: "favoriteMeal", title: "常记录餐次", systemImage: "fork.knife", tint: Color("IntakeColor")),
            .init(id: "checkIn", title: "累计打卡", systemImage: "checkmark.seal.fill", tint: Color("MilestoneColor")),
            .init(id: "weightConsistency", title: "体重记录稳定性", systemImage: "scalemass.fill", tint: Color("WeightColor")),
            .init(id: "cycleHistory", title: "周期历史", systemImage: "list.bullet.clipboard", tint: Color("MilestoneColor")),
            .init(id: "bestCycle", title: "历史最佳周期", systemImage: "medal.fill", tint: Color("MilestoneColor")),
            .init(id: "exerciseFrequency", title: "运动频率", systemImage: "figure.run", tint: Color("BurnColor")),
            .init(id: "exercise", title: "累计运动", systemImage: "bolt.heart.fill", tint: Color("BurnColor"))
        ]
    }

    private var activeOrder: [String] {
        isEditingDashboard ? draftOrder : TrendDashboardPreferences.order(for: .overall, defaults: defaultOrder)
    }

    private var activeRemoved: Set<String> {
        isEditingDashboard ? draftRemoved : TrendDashboardPreferences.removed(for: .overall, defaults: defaultOrder)
    }

    private var orderedItems: [TrendDashboardItem] {
        let byId = Dictionary(uniqueKeysWithValues: dashboardItems.map { ($0.id, $0) })
        return activeOrder.compactMap { byId[$0] }
    }

    private var removedItems: [TrendDashboardItem] {
        orderedItems.filter { activeRemoved.contains($0.id) }
    }

    private var currentPlan: Plan? {
        plans.first { $0.status == .active } ?? plans.first
    }

    var body: some View {
        ForEach(orderedItems) { item in
            if !activeRemoved.contains(item.id) {
                TrendDashboardEditableCard(
                    item: item,
                    isEditing: isEditingDashboard,
                    canRemove: visibleCount > 3,
                    onRemove: { removeItem(item.id) },
                    onDropItem: moveItem
                ) {
                    card(for: item.id)
                }
            }
        }

        if isEditingDashboard {
            TrendDashboardAddSection(items: removedItems, onAdd: addItem)
        }

        TrendDashboardEditButton(
            isEditing: isEditingDashboard,
            onEdit: {
                if isEditingDashboard {
                    saveEditing()
                } else {
                    startEditing()
                }
            },
            onReset: resetDashboard
        )
    }

    private var visibleCount: Int {
        defaultOrder.filter { !activeRemoved.contains($0) }.count
    }

    @ViewBuilder
    private func card(for id: String) -> some View {
        switch id {
        case "companion":
            CompanionDaysCard(plans: plans)
        case "journey":
            WeightJourneyCard(plans: plans, weights: allWeights)
        case "bmi":
            TrendBMICard(
                title: "长期 BMI",
                weights: allWeights,
                profile: profile,
                targetWeightKg: currentPlan?.targetWeightKg,
                emptyText: "记录体重后查看长期 BMI"
            )
        case "deficit":
            TotalDeficitEstimateCard(allFood: allFood, computedTDEE: computedTDEE)
        case "milestone":
            NextWeightMilestoneCard(plans: plans, weights: allWeights)
        case "streak":
            LongestRecordStreakCard(allFood: allFood, allExercise: allExercise)
        case "nutrition":
            NutritionBalanceCard(allFood: allFood)
        case "favoriteMeal":
            FavoriteMealCard(allFood: allFood)
        case "checkIn":
            TotalCheckInCard(allFood: allFood, allExercise: allExercise)
        case "weightConsistency":
            WeightConsistencyCard(weights: allWeights)
        case "cycleHistory":
            CycleHistoryCard(
                plans: plans,
                weights: allWeights,
                allFood: allFood,
                allExercise: allExercise
            )
        case "bestCycle":
            BestCycleCard(plans: plans, allWeights: allWeights)
        case "exerciseFrequency":
            OverallExerciseFrequencyCard(plans: plans, exercises: allExercise)
        case "exercise":
            CumulativeExerciseCard(exercises: allExercise)
        default:
            EmptyView()
        }
    }

    private func startEditing() {
        draftOrder = TrendDashboardPreferences.order(for: .overall, defaults: defaultOrder)
        draftRemoved = TrendDashboardPreferences.removed(for: .overall, defaults: defaultOrder)
        withAnimation(.smooth(duration: 0.22)) {
            isEditingDashboard = true
        }
    }

    private func cancelEditing() {
        withAnimation(.smooth(duration: 0.22)) {
            isEditingDashboard = false
        }
    }

    private func saveEditing() {
        TrendDashboardPreferences.save(scope: .overall, order: draftOrder, removed: draftRemoved)
        withAnimation(.smooth(duration: 0.22)) {
            isEditingDashboard = false
        }
    }

    private func resetDashboard() {
        TrendDashboardPreferences.reset(scope: .overall)
        draftOrder = defaultOrder
        draftRemoved = []
    }

    private func removeItem(_ id: String) {
        guard visibleCount > 3 else { return }
        withAnimation(.smooth(duration: 0.22)) {
            _ = draftRemoved.insert(id)
        }
    }

    private func addItem(_ id: String) {
        withAnimation(.smooth(duration: 0.22)) {
            _ = draftRemoved.remove(id)
        }
    }

    private func moveItem(_ draggedId: String, _ targetId: String) {
        guard draggedId != targetId,
              let from = draftOrder.firstIndex(of: draggedId),
              let to = draftOrder.firstIndex(of: targetId)
        else { return }
        withAnimation(.smooth(duration: 0.2)) {
            let moved = draftOrder.remove(at: from)
            draftOrder.insert(moved, at: to)
        }
    }
}

// MARK: - 4.1 + 4.2 减重旅程卡片（历史最高 → 当前对比）

private struct WeightJourneyCard: View {
    let plans:   [Plan]
    let weights: [WeightEntry]

    // Historical max: highest of all weight entries + all plan start weights
    private var historicalMaxKg: Double? {
        let fromEntries = weights.map { $0.weightKg }.max() ?? 0
        let fromPlans   = plans.map { $0.startWeightKg }.max() ?? 0
        let maxVal      = max(fromEntries, fromPlans)
        return maxVal > 0 ? maxVal : nil
    }

    private var currentWeightKg: Double? {
        weights.sorted(by: { $0.date < $1.date }).last?.weightKg
    }

    private var totalDays: Int {
        guard let earliest = plans.sorted(by: { $0.startDate < $1.startDate }).first?.startDate else { return 0 }
        return max(1, Calendar.current.dateComponents([.day], from: earliest, to: Date()).day ?? 0)
    }

    private var completedCycleCount: Int { plans.filter { $0.status == .completed }.count }
    private var totalCycleCount:     Int { plans.count }

    private func deltaColor(_ delta: Double) -> Color {
        if delta < -0.05 { return Color("WeightColor") }
        if delta > 0.05 { return Color("BurnColor") }
        return .secondary
    }

    private func feedbackText(delta: Double) -> String {
        if delta <= -10 { return FitCycleLocalization.string("长期变化非常明显，继续用稳定方式维持") }
        if delta < -0.05 { return FitCycleLocalization.string("累计趋势向下，已经有长期成果") }
        if delta > 0.05 { return FitCycleLocalization.string("当前高于历史最高基准，先恢复记录节奏") }
        return FitCycleLocalization.string("体重基本持平，记录会帮助发现突破口")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "trophy.fill").foregroundStyle(Color("MilestoneColor"))
                Text(FitCycleLocalization.string("减重旅程"))
                    .fitCycleCardTitle()
            }

            Group {
                if let maxKg = historicalMaxKg, let current = currentWeightKg {
                    VStack(alignment: .leading, spacing: 6) {
                        let delta = current - maxKg  // negative = lost

                        HStack(alignment: .center, spacing: 0) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(String(format: "%.1f", maxKg))
                                    .font(.system(size: 34, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color(.secondaryLabel))
                                Text(FitCycleLocalization.string("历史最高"))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }

                            Image(systemName: "arrow.right")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity)

                            VStack(alignment: .trailing, spacing: 2) {
                                Text(String(format: "%.1f", current))
                                    .font(.system(size: 34, weight: .bold, design: .rounded))
                                    .foregroundStyle(deltaColor(delta))
                                Text(FitCycleLocalization.string("当前体重"))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        if abs(delta) >= 0.05 {
                            HStack(spacing: 4) {
                                Image(systemName: delta < 0 ? "arrow.down.circle.fill" : "arrow.up.circle.fill")
                                    .font(.subheadline)
                                Text(delta < 0
                                     ? String(format: FitCycleLocalization.string("累计减重 %.1f kg"), abs(delta))
                                     : String(format: FitCycleLocalization.string("累计增重 %.1f kg"), delta))
                                    .font(.subheadline.weight(.medium))
                            }
                            .foregroundStyle(delta < 0 ? Color("WeightColor") : Color(.secondaryLabel))
                        }

                        Text(feedbackText(delta: delta))
                            .font(.caption)
                            .foregroundStyle(deltaColor(delta))
                            .lineLimit(1)

                        HStack(spacing: 14) {
                            if totalDays > 0 {
                                Label(String(format: FitCycleLocalization.string("%lld 天"), totalDays), systemImage: "calendar")
                            }
                            Label(String(format: FitCycleLocalization.string("%lld 个周期"), totalCycleCount), systemImage: "repeat.circle")
                            if completedCycleCount > 0 {
                                Label(String(format: FitCycleLocalization.string("%lld 个完成"), completedCycleCount), systemImage: "checkmark.circle.fill")
                                    .foregroundStyle(Color("IntakeColor"))
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    }
                } else if !plans.isEmpty {
                    HStack(spacing: 8) {
                        Image(systemName: "scalemass.fill").foregroundStyle(Color("WeightColor").opacity(0.5))
                        Text(FitCycleLocalization.string("记录体重以追踪减重旅程"))
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                } else {
                    HStack(spacing: 8) {
                        Image(systemName: "flag").foregroundStyle(.secondary.opacity(0.5))
                        Text(FitCycleLocalization.string("创建第一个减脂周期，开启旅程"))
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}

// MARK: - 4.3 周期历史列表（点击已完成周期打开报告）

private struct CycleHistoryCard: View {
    let plans:       [Plan]
    let weights:     [WeightEntry]
    let allFood:     [FoodEntry]
    let allExercise: [ExerciseEntry]

    @State private var tappedPlan: Plan?

    private var sortedPlans: [Plan] {
        plans.sorted(by: { $0.startDate > $1.startDate })
    }

    private func endWeight(for plan: Plan) -> Double? {
        let end = Calendar.current.date(byAdding: .day, value: plan.duration.days, to: plan.startDate)!
        return weights
            .filter { $0.date >= plan.startDate && $0.date <= end }
            .sorted(by: { $0.date < $1.date })
            .last?.weightKg
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "list.bullet.clipboard").foregroundStyle(Color("MilestoneColor"))
                Text(FitCycleLocalization.string("周期历史"))
                    .fitCycleCardTitle()
            }

            if sortedPlans.isEmpty {
                Text(FitCycleLocalization.string("暂无周期记录"))
                    .font(.subheadline).foregroundStyle(.secondary)
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(Array(sortedPlans.enumerated()), id: \.element.id) { idx, plan in
                            let row = CycleHistoryRow(
                                plan:        plan,
                                endWeight:   endWeight(for: plan)
                            )

                            if plan.status == .completed {
                                Button { tappedPlan = plan } label: {
                                    HStack {
                                        row
                                        Image(systemName: "chevron.right")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .fitCyclePressableCard()
                            } else {
                                row
                            }

                            if idx < sortedPlans.count - 1 {
                                Divider().padding(.vertical, 6)
                            }
                        }
                    }
                }
                .scrollIndicators(.hidden)
            }
        }
        .fitCycleTrendCard(alignment: .topLeading)
        .sheet(item: $tappedPlan) { plan in
            PlanSummaryReportView(
                plan:        plan,
                allFood:     allFood,
                allExercise: allExercise,
                allWeights:  weights
            )
        }
    }
}

private struct CycleHistoryRow: View {
    let plan:      Plan
    let endWeight: Double?

    private var statusLabel: (text: String, color: Color) {
        switch plan.status {
        case .active:    return (FitCycleLocalization.string("进行中"), Color("IntakeColor"))
        case .completed: return (FitCycleLocalization.string("已完成"), Color("MilestoneColor"))
        case .abandoned: return (FitCycleLocalization.string("已放弃"), Color(.secondaryLabel))
        }
    }

    private var dateLabel: String {
        let sameYear = Calendar.current.component(.year, from: plan.startDate) == Calendar.current.component(.year, from: Date())
        return FitCycleLocalization.formattedMonthDay(plan.startDate, includeYear: !sameYear)
    }

    private var weightChangeLabel: String {
        guard let end = endWeight else {
            return String(format: FitCycleLocalization.string("起始 %.1f kg"), plan.startWeightKg)
        }
        let delta = end - plan.startWeightKg
        let sign = delta < 0 ? "" : "+"
        return String(format: "%.1f → %.1f kg（%@%.1f）",
                      plan.startWeightKg, end, sign, delta)
    }

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            Text(String(format: FitCycleLocalization.string("%lld天"), plan.duration.days))
                .font(.caption2.weight(.bold).monospacedDigit())
                .foregroundStyle(.white)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(statusLabel.color, in: Capsule())

            VStack(alignment: .leading, spacing: 2) {
                Text(dateLabel)
                    .font(.subheadline.weight(.medium))
                Text(weightChangeLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(statusLabel.text)
                .font(.caption2.weight(.medium))
                .foregroundStyle(statusLabel.color)
        }
    }
}

// MARK: - 累计缺口估算

private struct TotalDeficitEstimateCard: View {
    let allFood:      [FoodEntry]
    let computedTDEE: Double

    private var estimate: (deficit: Double, days: Int)? {
        let byDay = Dictionary(grouping: allFood) { Calendar.current.startOfDay(for: $0.date) }
        guard !byDay.isEmpty, computedTDEE > 0 else { return nil }
        let deficit = byDay.reduce(0.0) { sum, pair in
            let intake = pair.value.reduce(0.0) { $0 + $1.kcal }
            return sum + computedTDEE - intake
        }
        return (deficit, byDay.count)
    }

    private var statusColor: Color {
        guard let estimate else { return Color("BurnColor") }
        if estimate.deficit >= 7700 { return Color("IntakeColor") }
        if estimate.deficit >= 0 { return Color("BurnColor") }
        return Color("BurnColor")
    }

    private var feedbackText: String {
        guard let estimate else { return "" }
        if estimate.deficit >= 7700 { return FitCycleLocalization.string("长期缺口已经形成，保持比加码更重要") }
        if estimate.deficit >= 0 { return FitCycleLocalization.string("累计方向正确，继续积累记录") }
        return FitCycleLocalization.string("累计为热量盈余，先找回日常预算感")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "sum").foregroundStyle(Color("BurnColor"))
                Text(FitCycleLocalization.string("累计热量缺口"))
                    .fitCycleCardTitle()
            }

            Group {
                if let estimate {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text(String(format: "%.0f", estimate.deficit))
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .foregroundStyle(statusColor)
                            Text("kcal")
                                .font(.title3.weight(.medium))
                                .foregroundStyle(.secondary)
                            Spacer()
                        }
                        Text(String(format: FitCycleLocalization.string("约 %.2f kg 脂肪能量 · 基于 %d 天饮食"), estimate.deficit / 7700.0, estimate.days))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        Text(feedbackText)
                            .font(.caption)
                            .foregroundStyle(statusColor)
                            .lineLimit(1)
                    }
                } else {
                    Text(FitCycleLocalization.string("记录饮食后查看长期缺口估算"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}

// MARK: - 下个减重里程碑

private struct NextWeightMilestoneCard: View {
    let plans:   [Plan]
    let weights: [WeightEntry]

    private let milestones = [1.0, 3.0, 5.0, 10.0, 15.0, 20.0, 30.0, 40.0, 50.0]

    private var historicalMaxKg: Double? {
        let maxWeight = weights.map { $0.weightKg }.max() ?? 0
        let maxPlan = plans.map { $0.startWeightKg }.max() ?? 0
        let result = max(maxWeight, maxPlan)
        return result > 0 ? result : nil
    }

    private var currentKg: Double? {
        weights.sorted(by: { $0.date < $1.date }).last?.weightKg
    }

    private var progress: (lost: Double, next: Double, remaining: Double, ratio: Double)? {
        guard let historicalMaxKg, let currentKg else { return nil }
        let lost = max(0, historicalMaxKg - currentKg)
        guard let next = milestones.first(where: { $0 > lost }) else {
            return (lost, milestones.last ?? lost, 0, 1)
        }
        let previous = milestones.last(where: { $0 <= lost }) ?? 0
        let span = max(0.1, next - previous)
        return (lost, next, next - lost, min(max((lost - previous) / span, 0), 1))
    }

    private var milestoneColor: Color {
        guard let progress else { return Color("MilestoneColor") }
        if progress.remaining <= 0 { return Color("IntakeColor") }
        if progress.ratio >= 0.75 { return Color("MilestoneColor") }
        return Color("WeightColor")
    }

    private var feedbackText: String {
        guard let progress else { return "" }
        if progress.remaining <= 0 { return FitCycleLocalization.string("已完成全部减重里程碑") }
        if progress.ratio >= 0.75 { return FitCycleLocalization.string("已经很接近下个勋章，稳住节奏") }
        return FitCycleLocalization.string("下个里程碑还需要时间，先专注本周")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "medal.fill").foregroundStyle(Color("MilestoneColor"))
                Text(FitCycleLocalization.string("下个减重里程碑"))
                    .fitCycleCardTitle()
            }

            Group {
                if let progress {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text(String(format: "%.1f", progress.remaining))
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .foregroundStyle(milestoneColor)
                            Text(progress.remaining <= 0 ? FitCycleLocalization.string("已全达成") : "kg")
                                .font(.title3.weight(.medium))
                                .foregroundStyle(.secondary)
                            Spacer()
                        }

                        FitCycleProgressBar(value: progress.ratio, tint: milestoneColor)
                        Text(progress.remaining <= 0
                             ? String(format: FitCycleLocalization.string("已累计减重 %.1f kg"), progress.lost)
                             : String(format: FitCycleLocalization.string("距 %.0f kg 勋章还差 %.1f kg"), progress.next, progress.remaining))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        Text(feedbackText)
                            .font(.caption)
                            .foregroundStyle(milestoneColor)
                            .lineLimit(1)
                    }
                } else {
                    Text(FitCycleLocalization.string("记录体重后查看下个勋章距离"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}

// MARK: - 最常记录餐次

private struct FavoriteMealCard: View {
    let allFood: [FoodEntry]

    private var topMeal: (meal: MealType, count: Int)? {
        let grouped = Dictionary(grouping: allFood, by: { $0.mealType })
        guard let top = grouped.max(by: { $0.value.count < $1.value.count }) else { return nil }
        return (top.key, top.value.count)
    }

    private var uniqueFoodCount: Int {
        Set(allFood.map { $0.foodNameZh }).count
    }

    private var varietyColor: Color {
        if uniqueFoodCount >= 80 { return Color("IntakeColor") }
        if uniqueFoodCount >= 30 { return Color("IntakeWarningColor") }
        return Color("BurnColor")
    }

    private var feedbackText: String {
        if uniqueFoodCount >= 80 { return FitCycleLocalization.string("食物选择很丰富，记录库越来越贴近你") }
        if uniqueFoodCount >= 30 { return FitCycleLocalization.string("饮食样本正在变丰富，趋势会更准") }
        return FitCycleLocalization.string("食物种类偏少，继续记录常吃食物")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "fork.knife").foregroundStyle(Color("IntakeColor"))
                Text(FitCycleLocalization.string("饮食记录偏好"))
                    .fitCycleCardTitle()
            }

            Group {
                if let topMeal {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text(topMeal.meal.displayName)
                                .font(.system(size: 34, weight: .bold, design: .rounded))
                                .foregroundStyle(varietyColor)
                                .lineLimit(1)
                            Spacer()
                        }
                        Text(String(format: FitCycleLocalization.string("%lld 条记录 · 已尝试 %lld 种食物"), topMeal.count, uniqueFoodCount))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        Text(feedbackText)
                            .font(.caption)
                            .foregroundStyle(varietyColor)
                            .lineLimit(1)
                    }
                } else {
                    Text(FitCycleLocalization.string("记录饮食后查看自己的饮食模式"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}

// MARK: - 长期运动频率

private struct OverallExerciseFrequencyCard: View {
    let plans:     [Plan]
    let exercises: [ExerciseEntry]

    private var startDate: Date? {
        let planStart = plans.map { $0.startDate }.min()
        let exerciseStart = exercises.map { $0.date }.min()
        switch (planStart, exerciseStart) {
        case let (.some(planStart), .some(exerciseStart)): return min(planStart, exerciseStart)
        case let (.some(planStart), .none): return planStart
        case let (.none, .some(exerciseStart)): return exerciseStart
        case (.none, .none): return nil
        }
    }

    private var activeDays: Int {
        Set(exercises.map { Calendar.current.startOfDay(for: $0.date) }).count
    }

    private var weeklyFrequency: Double? {
        guard let startDate else { return nil }
        let days = max(1, Calendar.current.dateComponents([.day], from: startDate, to: Date()).day ?? 1)
        return Double(activeDays) / Double(days) * 7.0
    }

    private var frequencyColor: Color {
        guard let weeklyFrequency else { return Color("BurnColor") }
        if weeklyFrequency >= 3 { return Color("IntakeColor") }
        if weeklyFrequency >= 1.5 { return Color("IntakeWarningColor") }
        return Color("BurnColor")
    }

    private var feedbackText: String {
        guard let weeklyFrequency else { return "" }
        if weeklyFrequency >= 3 { return FitCycleLocalization.string("长期频率很好，维持比猛增更重要") }
        if weeklyFrequency >= 1.5 { return FitCycleLocalization.string("运动节奏正在形成，向每周 3 天靠近") }
        return FitCycleLocalization.string("长期运动偏少，先从低强度活动开始")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "figure.walk.motion").foregroundStyle(Color("BurnColor"))
                Text(FitCycleLocalization.string("长期运动频率"))
                    .fitCycleCardTitle()
            }

            Group {
                if let weeklyFrequency, activeDays > 0 {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text(String(format: "%.1f", weeklyFrequency))
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .foregroundStyle(frequencyColor)
                            Text(FitCycleLocalization.string("天/周"))
                                .font(.title3.weight(.medium))
                                .foregroundStyle(frequencyColor.opacity(0.8))
                            Spacer()
                        }
                        Text(String(format: FitCycleLocalization.string("%@ · 累计 %lld 天"), feedbackText, Int64(activeDays)))
                            .font(.caption)
                            .foregroundStyle(frequencyColor)
                    }
                } else {
                    Text(FitCycleLocalization.string("记录运动后查看长期运动节奏"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}

// MARK: - 4.4 累计运动统计

private struct CumulativeExerciseCard: View {
    let exercises: [ExerciseEntry]

    private var totalMinutes: Int {
        var sum = 0.0
        for e in exercises { sum += e.durationMinutes }
        return Int(sum)
    }

    private var totalKcal: Double {
        exercises.reduce(0.0) { $0 + $1.kcal }
    }

    private var activeDays: Int {
        Set(exercises.map { Calendar.current.startOfDay(for: $0.date) }).count
    }

    private var topExercise: (name: String, minutes: Int)? {
        var grouped: [String: Double] = [:]
        for e in exercises { grouped[e.displayName, default: 0.0] += e.durationMinutes }
        guard let top = grouped.max(by: { $0.value < $1.value }) else { return nil }
        return (top.key, Int(top.value))
    }

    private var exerciseColor: Color {
        if activeDays >= 30 { return Color("IntakeColor") }
        if activeDays >= 10 { return Color("IntakeWarningColor") }
        return Color("BurnColor")
    }

    private var feedbackText: String {
        if activeDays >= 30 { return FitCycleLocalization.string("长期运动基础已经建立") }
        if activeDays >= 10 { return FitCycleLocalization.string("运动记录开始累积成习惯") }
        return FitCycleLocalization.string("继续增加运动记录，长期对比会更有价值")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "figure.strengthtraining.traditional").foregroundStyle(Color("BurnColor"))
                Text(FitCycleLocalization.string("运动总览"))
                    .fitCycleCardTitle()
            }

            Group {
                if exercises.isEmpty {
                    HStack(spacing: 8) {
                        Image(systemName: "figure.run").foregroundStyle(Color("BurnColor").opacity(0.4))
                        Text(FitCycleLocalization.string("暂无运动记录"))
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text("\(totalMinutes)")
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .foregroundStyle(exerciseColor)
                            Text(FitCycleLocalization.string("分钟"))
                                .font(.title3.weight(.medium))
                                .foregroundStyle(exerciseColor.opacity(0.8))
                            Spacer()
                            Text(String(format: "%.0f kcal", totalKcal))
                                .font(.subheadline.weight(.medium).monospacedDigit())
                                .foregroundStyle(.secondary)
                        }

                        HStack(spacing: 16) {
                            Label(String(format: FitCycleLocalization.string("%lld 天"), activeDays), systemImage: "calendar.badge.checkmark")
                            if let top = topExercise {
                                Label(String(format: FitCycleLocalization.string("%@ %lld分钟"), top.name, top.minutes), systemImage: "star.fill")
                                    .foregroundStyle(Color("MilestoneColor"))
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        Text(feedbackText)
                            .font(.caption)
                            .foregroundStyle(exerciseColor)
                            .lineLimit(1)
                    }
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}

// MARK: - 陪伴天数

private struct CompanionDaysCard: View {
    let plans: [Plan]

    private var companionDays: Int {
        guard let earliest = plans.sorted(by: { $0.startDate < $1.startDate }).first else { return 0 }
        return max(1, Calendar.current.dateComponents([.day], from: earliest.startDate, to: Date()).day ?? 0)
    }

    private var feedbackText: String {
        if companionDays >= 100 { return FitCycleLocalization.string("已经陪你跨过 100 天，长期主义很重要") }
        if companionDays >= 30 { return FitCycleLocalization.string("一个月以上的记录正在变成资产") }
        return FitCycleLocalization.string("刚开始的每一天记录都很关键")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "heart.fill").foregroundStyle(Color("CompanionColor"))
                Text(FitCycleLocalization.string("陪伴天数"))
                    .fitCycleCardTitle()
            }

            Group {
                if !plans.isEmpty {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text("\(companionDays)")
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .foregroundStyle(Color("CompanionColor"))
                            Text(FitCycleLocalization.string("天")).font(.title3.weight(.medium)).foregroundStyle(Color("CompanionColor").opacity(0.8))
                            Spacer()
                        }
                        Text(feedbackText).font(.caption).foregroundStyle(.secondary)
                    }
                } else {
                    HStack(spacing: 8) {
                        Image(systemName: "heart").foregroundStyle(Color("CompanionColor").opacity(0.4))
                        Text(FitCycleLocalization.string("创建第一个周期，开启记录")).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}

// MARK: - 最长连续记录

private struct LongestRecordStreakCard: View {
    let allFood:     [FoodEntry]
    let allExercise: [ExerciseEntry]

    private var recordDays: [Date] {
        let cal = Calendar.current
        var days = Set<Date>()
        for f in allFood     { days.insert(cal.startOfDay(for: f.date)) }
        for e in allExercise { days.insert(cal.startOfDay(for: e.date)) }
        return days.sorted()
    }

    private var longestStreak: Int {
        let days = recordDays
        guard !days.isEmpty else { return 0 }

        let cal = Calendar.current
        var best = 1
        var current = 1

        for index in 1..<days.count {
            let previous = days[index - 1]
            let currentDay = days[index]
            let gap = cal.dateComponents([.day], from: previous, to: currentDay).day ?? 0

            if gap == 1 {
                current += 1
            } else if gap > 1 {
                current = 1
            }
            best = max(best, current)
        }

        return best
    }

    private var currentStreak: Int {
        let days = Set(recordDays)
        guard !days.isEmpty else { return 0 }

        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let yesterday = cal.date(byAdding: .day, value: -1, to: today)!
        var cursor = days.contains(today) ? today : yesterday
        var streak = 0

        while days.contains(cursor) {
            streak += 1
            cursor = cal.date(byAdding: .day, value: -1, to: cursor)!
        }

        return streak
    }

    private var streakColor: Color {
        if longestStreak >= 30 { return Color("MilestoneColor") }
        if longestStreak >= 7 { return Color("IntakeColor") }
        return Color("IntakeWarningColor")
    }

    private var feedbackText: String {
        if currentStreak >= 7 { return FitCycleLocalization.string("当前连续记录很好，继续保留节奏") }
        if longestStreak >= 7 { return FitCycleLocalization.string("你曾经连续一周做到过，可以再接回来") }
        return FitCycleLocalization.string("先完成连续 3 天，趋势会更清楚")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "flame.fill").foregroundStyle(Color("MilestoneColor"))
                Text(FitCycleLocalization.string("连续记录"))
                    .fitCycleCardTitle()
            }

            Group {
                if longestStreak > 0 {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text("\(longestStreak)")
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .foregroundStyle(streakColor)
                            Text(FitCycleLocalization.string("天")).font(.title3.weight(.medium)).foregroundStyle(streakColor.opacity(0.8))
                            Spacer()
                        }

                        Text(currentStreak > 0 ? feedbackText + String(format: FitCycleLocalization.string(" · 当前 %lld 天"), currentStreak) : feedbackText)
                            .font(.caption)
                            .foregroundStyle(streakColor)
                    }
                } else {
                    HStack(spacing: 8) {
                        Image(systemName: "flame").foregroundStyle(Color("MilestoneColor").opacity(0.4))
                        Text(FitCycleLocalization.string("连续记录会让趋势更准确")).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}

// MARK: - 饮食结构长期均值

private struct NutritionBalanceCard: View {
    let allFood: [FoodEntry]

    private var foodDays: Int {
        Set(allFood.map { Calendar.current.startOfDay(for: $0.date) }).count
    }

    private var dailyProtein: Double {
        guard foodDays > 0 else { return 0 }
        return allFood.reduce(0.0) { $0 + $1.protein } / Double(foodDays)
    }

    private var totalMacros: (protein: Double, carbs: Double, fat: Double) {
        allFood.reduce((0, 0, 0)) { partial, food in
            (
                partial.protein + food.protein,
                partial.carbs + food.carbs,
                partial.fat + food.fat
            )
        }
    }

    private var proteinEnergyRatio: Int {
        let macros = totalMacros
        let proteinKcal = macros.protein * 4
        let carbsKcal = macros.carbs * 4
        let fatKcal = macros.fat * 9
        let total = proteinKcal + carbsKcal + fatKcal
        guard total > 0 else { return 0 }
        return Int((proteinKcal / total * 100).rounded())
    }

    private var proteinColor: Color {
        if dailyProtein >= 80 { return Color("IntakeColor") }
        if dailyProtein >= 50 { return Color("IntakeWarningColor") }
        return Color("BurnColor")
    }

    private var feedbackText: String {
        if dailyProtein >= 80 { return FitCycleLocalization.string("长期蛋白摄入较稳") }
        if dailyProtein >= 50 { return FitCycleLocalization.string("蛋白基本覆盖，仍可继续优化") }
        return FitCycleLocalization.string("长期蛋白偏低，减脂期建议提高")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "fork.knife.circle.fill").foregroundStyle(Color("IntakeColor"))
                Text(FitCycleLocalization.string("饮食结构"))
                    .fitCycleCardTitle()
            }

            Group {
                if foodDays > 0 {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text("\(Int(dailyProtein.rounded()))")
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .foregroundStyle(proteinColor)
                            Text(FitCycleLocalization.string("g 蛋白/天")).font(.title3.weight(.medium)).foregroundStyle(proteinColor.opacity(0.8))
                            Spacer()
                        }

                        Text(String(format: FitCycleLocalization.string("蛋白供能约 %lld%% · 基于 %lld 天饮食记录"), proteinEnergyRatio, foodDays))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        Text(feedbackText)
                            .font(.caption)
                            .foregroundStyle(proteinColor)
                            .lineLimit(1)
                    }
                } else {
                    HStack(spacing: 8) {
                        Image(systemName: "fork.knife").foregroundStyle(Color("IntakeColor").opacity(0.4))
                        Text(FitCycleLocalization.string("记录饮食后查看长期营养结构")).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}

// MARK: - 累计打卡天数

private struct TotalCheckInCard: View {
    let allFood:     [FoodEntry]
    let allExercise: [ExerciseEntry]

    private var totalDays: Int {
        let cal = Calendar.current
        var days = Set<Date>()
        for f in allFood     { days.insert(cal.startOfDay(for: f.date)) }
        for e in allExercise { days.insert(cal.startOfDay(for: e.date)) }
        return days.count
    }

    private var checkInColor: Color {
        if totalDays >= 100 { return Color("MilestoneColor") }
        if totalDays >= 30 { return Color("IntakeColor") }
        return Color("IntakeWarningColor")
    }

    private var feedbackText: String {
        if totalDays >= 100 { return FitCycleLocalization.string("长期记录资产已经很扎实") }
        if totalDays >= 30 { return FitCycleLocalization.string("记录习惯已经跨过一个月") }
        return FitCycleLocalization.string("每多一天记录，趋势就更可靠")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "checkmark.seal.fill").foregroundStyle(Color("IntakeColor"))
                Text(FitCycleLocalization.string("累计打卡"))
                    .fitCycleCardTitle()
            }

            Group {
                if totalDays > 0 {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text("\(totalDays)")
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .foregroundStyle(checkInColor)
                            Text(FitCycleLocalization.string("天")).font(.title3.weight(.medium)).foregroundStyle(checkInColor.opacity(0.8))
                            Spacer()
                        }
                        Text(feedbackText).font(.caption).foregroundStyle(checkInColor)
                    }
                } else {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.seal").foregroundStyle(Color("IntakeColor").opacity(0.4))
                        Text(FitCycleLocalization.string("开始记录，打卡第一天")).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}

// MARK: - 体重记录稳定性

private struct WeightConsistencyCard: View {
    let weights: [WeightEntry]

    private var sortedWeights: [WeightEntry] {
        weights.sorted(by: { $0.date < $1.date })
    }

    private var uniqueDays: [Date] {
        Array(Set(weights.map { Calendar.current.startOfDay(for: $0.date) })).sorted()
    }

    private var averageIntervalDays: Int? {
        let days = uniqueDays
        guard days.count >= 2 else { return nil }

        let cal = Calendar.current
        let gaps = (1..<days.count).map {
            max(1, cal.dateComponents([.day], from: days[$0 - 1], to: days[$0]).day ?? 1)
        }
        let avg = Double(gaps.reduce(0, +)) / Double(gaps.count)
        return max(1, Int(avg.rounded()))
    }

    private var recentDelta: Double? {
        guard sortedWeights.count >= 2 else { return nil }
        return sortedWeights[sortedWeights.count - 1].weightKg - sortedWeights[sortedWeights.count - 2].weightKg
    }

    private var consistencyColor: Color {
        guard let interval = averageIntervalDays else { return Color("WeightColor") }
        if interval <= 3 { return Color("IntakeColor") }
        if interval <= 7 { return Color("IntakeWarningColor") }
        return Color("BurnColor")
    }

    private var feedbackText: String {
        guard let interval = averageIntervalDays else { return FitCycleLocalization.string("再记录一次即可看到变化节奏") }
        if interval <= 3 { return FitCycleLocalization.string("体重记录很稳定，趋势可信度高") }
        if interval <= 7 { return FitCycleLocalization.string("每周都有体重记录，足够观察趋势") }
        return FitCycleLocalization.string("体重记录间隔偏长，建议每周至少一次")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "scalemass.fill").foregroundStyle(Color("WeightColor"))
                Text(FitCycleLocalization.string("体重记录"))
                    .fitCycleCardTitle()
            }

            Group {
                if !uniqueDays.isEmpty {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text("\(uniqueDays.count)")
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .foregroundStyle(consistencyColor)
                            Text(FitCycleLocalization.string("次")).font(.title3.weight(.medium)).foregroundStyle(consistencyColor.opacity(0.8))
                            Spacer()
                        }

                        if let interval = averageIntervalDays {
                            Text(String(format: FitCycleLocalization.string("平均每 %lld 天记录一次 · %@"), interval, feedbackText) + recentDeltaText)
                                .font(.caption)
                                .foregroundStyle(consistencyColor)
                                .lineLimit(1)
                        } else {
                            Text(FitCycleLocalization.string("再记录一次即可看到变化节奏"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                } else {
                    HStack(spacing: 8) {
                        Image(systemName: "scalemass").foregroundStyle(Color("WeightColor").opacity(0.4))
                        Text(FitCycleLocalization.string("记录体重以建立长期趋势")).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }

    private var recentDeltaText: String {
        guard let delta = recentDelta, abs(delta) >= 0.05 else { return "" }
        let sign = delta > 0 ? "+" : ""
        return String(format: FitCycleLocalization.string(" · 最近 %@%.1f kg"), sign, delta)
    }
}

// MARK: - 历史最佳周期

private struct BestCycleCard: View {
    let plans:      [Plan]
    let allWeights: [WeightEntry]

    private var bestCycle: (plan: Plan, lostKg: Double)? {
        let completed = plans.filter { $0.status == .completed }
        guard !completed.isEmpty else { return nil }
        let results: [(Plan, Double)] = completed.compactMap { plan in
            let end = Calendar.current.date(byAdding: .day, value: plan.duration.days, to: plan.startDate)!
            let endWeight = allWeights
                .filter { $0.date >= plan.startDate && $0.date <= end }
                .sorted(by: { $0.date < $1.date })
                .last?.weightKg ?? plan.startWeightKg
            let lost = plan.startWeightKg - endWeight
            return lost > 0 ? (plan, lost) : nil
        }
        return results.max(by: { $0.1 < $1.1 }).map { (plan: $0.0, lostKg: $0.1) }
    }

    var body: some View {
        if let best = bestCycle {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "trophy.fill").foregroundStyle(Color("MilestoneColor"))
                    Text(FitCycleLocalization.string("历史最佳周期"))
                    .fitCycleCardTitle()
                }

                VStack(alignment: .leading, spacing: 7) {
                    HStack(alignment: .lastTextBaseline, spacing: 4) {
                        Text(String(format: "%.1f", best.lostKg))
                            .font(.system(size: 44, weight: .bold, design: .rounded))
                            .foregroundStyle(Color("WeightColor"))
                        Text(FitCycleLocalization.string("kg 减重")).font(.title3.weight(.medium)).foregroundStyle(.secondary)
                        Spacer()
                    }

                    let dateText = FitCycleLocalization.formattedMonthDay(best.plan.startDate)
                    Text(String(format: FitCycleLocalization.string("%@ 开始 · %lld 天周期"), dateText, best.plan.duration.days))
                        .font(.caption).foregroundStyle(.secondary)
                }
                .fitCycleTrendCardContent()
            }
            .fitCycleTrendCard()
        }
    }
}
