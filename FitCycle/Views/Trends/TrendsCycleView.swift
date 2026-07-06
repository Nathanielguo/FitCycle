import SwiftUI

// MARK: - Cycle View Container

struct TrendsCycleView: View {
    let plan:             Plan?
    let allFood:          [FoodEntry]
    let allExercise:      [ExerciseEntry]
    let allWeights:       [WeightEntry]
    let recentDailyBurns: [Date: Double]
    let computedTDEE:     Double
    let profile:          UserProfile?

    private let engine = CalculationEngine()

    @State private var isEditingDashboard = false
    @State private var draftOrder: [String] = []
    @State private var draftRemoved: Set<String> = []

    private var cycleStart: Date {
        plan?.startDate ?? Calendar.current.date(byAdding: .day, value: -29, to: Date())!
    }
    private var cycleEnd: Date {
        guard let p = plan else { return Date() }
        let end = Calendar.current.date(byAdding: .day, value: p.duration.days - 1, to: p.startDate)!
        return min(Date(), end)
    }

    private var cycleWeights: [WeightEntry] {
        allWeights.filter { $0.date >= cycleStart && $0.date <= cycleEnd }.sorted { $0.date < $1.date }
    }
    private var cycleFood: [FoodEntry] {
        allFood.filter { $0.date >= cycleStart && $0.date <= cycleEnd }
    }
    private var cycleExercise: [ExerciseEntry] {
        allExercise.filter { $0.date >= cycleStart && $0.date <= cycleEnd }
    }

    private var intakeLimit: Double {
        guard let p = plan, let prof = profile else { return computedTDEE }
        let weightLoss = max(0, p.startWeightKg - p.targetWeightKg)
        let budget = engine.calculateDailyBudget(tdee: computedTDEE, targetWeightLossKg: weightLoss, durationDays: p.duration.days)
        let minIntake: Double = prof.gender == .female ? 1200 : 1500
        return max(budget.intakeLimit, minIntake)
    }

    // Best day: largest positive deficit, requires ≥3 days with food records
    private var cycleBestDay: (date: Date, deficit: Double)? {
        let cal   = Calendar.current
        let byDay = Dictionary(grouping: cycleFood) { cal.startOfDay(for: $0.date) }
        guard byDay.count >= 3 else { return nil }
        let candidates = byDay.compactMap { (day, entries) -> (Date, Double)? in
            let intake  = entries.reduce(0.0) { $0 + $1.kcal }
            let burn    = recentDailyBurns[day] ?? computedTDEE
            let deficit = burn - intake
            return deficit > 0 ? (day, deficit) : nil
        }
        return candidates.max(by: { $0.1 < $1.1 }).map { (date: $0.0, deficit: $0.1) }
    }

    private var defaultOrder: [String] { dashboardItems.map(\.id) }

    private var dashboardItems: [TrendDashboardItem] {
        var items: [TrendDashboardItem] = [
            .init(id: "projected", title: "预计达成日期", systemImage: "flag.checkered", tint: Color("MilestoneColor")),
            .init(id: "weight", title: "体重趋势", systemImage: "scalemass", tint: Color("WeightColor")),
            .init(id: "bmi", title: "周期 BMI", systemImage: "person.text.rectangle.fill", tint: Color("BMIColor")),
            .init(id: "days", title: "周期进度", systemImage: "calendar", tint: Color("TrendBlueColor")),
            .init(id: "pace", title: "剩余目标节奏", systemImage: "speedometer", tint: Color("TrendOrangeColor")),
            .init(id: "deficit", title: "每日平均缺口", systemImage: "flame", tint: Color("BurnColor")),
            .init(id: "bank", title: "累计热量缺口", systemImage: "banknote.fill", tint: Color("TrendMintColor")),
            .init(id: "protein", title: "周期蛋白均值", systemImage: "fork.knife.circle.fill", tint: Color("TrendTealColor")),
            .init(id: "delta", title: "每次变化", systemImage: "arrow.left.arrow.right", tint: Color("WeightColor")),
            .init(id: "exerciseStats", title: "运动记录", systemImage: "figure.run", tint: Color("BurnColor")),
            .init(id: "weekly", title: "本周打卡", systemImage: "checkmark.seal.fill", tint: Color("IntakeColor"))
        ]
        if cycleBestDay != nil {
            items.append(.init(id: "bestDay", title: "最佳一天", systemImage: "sparkles", tint: Color("MilestoneColor")))
        }
        return items
    }

    private var activeOrder: [String] {
        isEditingDashboard ? draftOrder : TrendDashboardPreferences.order(for: .cycle, defaults: defaultOrder)
    }

    private var activeRemoved: Set<String> {
        isEditingDashboard ? draftRemoved : TrendDashboardPreferences.removed(for: .cycle, defaults: defaultOrder)
    }

    private var orderedItems: [TrendDashboardItem] {
        let byId = Dictionary(uniqueKeysWithValues: dashboardItems.map { ($0.id, $0) })
        return activeOrder.compactMap { byId[$0] }
    }

    private var removedItems: [TrendDashboardItem] {
        orderedItems.filter { activeRemoved.contains($0.id) }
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
        case "projected":
            ProjectedDateCard(weights: cycleWeights, plan: plan)
        case "weight":
            CycleWeightSummaryCard(weights: cycleWeights, plan: plan)
        case "bmi":
            TrendBMICard(
                title: "周期 BMI",
                weights: cycleWeights,
                profile: profile,
                targetWeightKg: plan?.targetWeightKg,
                emptyText: "记录本周期体重后查看 BMI"
            )
        case "days":
            CycleProgressDaysCard(plan: plan)
        case "pace":
            CycleRemainingGoalCard(weights: cycleWeights, plan: plan)
        case "deficit":
            CycleDailyDeficitCard(
                food: cycleFood,
                recentDailyBurns: recentDailyBurns,
                computedTDEE: computedTDEE,
                intakeLimit: intakeLimit
            )
        case "bank":
            CycleCalorieBankCard(
                food: cycleFood,
                recentDailyBurns: recentDailyBurns,
                computedTDEE: computedTDEE
            )
        case "protein":
            CycleProteinAverageCard(food: cycleFood)
        case "delta":
            CycleWeightDeltaCard(weights: cycleWeights)
        case "exerciseStats":
            ExerciseStatsCard(exercises: cycleExercise)
        case "weekly":
            WeeklyCheckInCard(allFood: allFood, allExercise: allExercise)
        case "bestDay":
            if let best = cycleBestDay {
                BestDayCard(date: best.date, deficit: best.deficit)
            }
        default:
            EmptyView()
        }
    }

    private func startEditing() {
        draftOrder = TrendDashboardPreferences.order(for: .cycle, defaults: defaultOrder)
        draftRemoved = TrendDashboardPreferences.removed(for: .cycle, defaults: defaultOrder)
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
        TrendDashboardPreferences.save(scope: .cycle, order: draftOrder, removed: draftRemoved)
        withAnimation(.smooth(duration: 0.22)) {
            isEditingDashboard = false
        }
    }

    private func resetDashboard() {
        TrendDashboardPreferences.reset(scope: .cycle)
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

// MARK: - 3.1 预计达成日期（英雄卡）

private enum ProjectionState {
    case goalAchieved
    case insufficient
    case wrongDirection
    case projected(Date)
}

private struct ProjectedDateCard: View {
    let weights: [WeightEntry]
    let plan: Plan?

    private var projectionState: ProjectionState {
        guard let p = plan else { return .insufficient }
        guard let current = weights.last?.weightKg else { return .insufficient }

        if current <= p.targetWeightKg { return .goalAchieved }

        let sevenDaysAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date())!
        let recent = weights.filter { $0.date >= sevenDaysAgo }
        let analysisPoints = recent.count >= 2 ? recent : Array(weights)

        guard analysisPoints.count >= 2 else { return .insufficient }

        let sorted  = analysisPoints.sorted { $0.date < $1.date }
        let dayDiff = Calendar.current.dateComponents([.day], from: sorted.first!.date, to: sorted.last!.date).day ?? 0
        guard dayDiff > 0 else { return .insufficient }

        let velocity = (sorted.last!.weightKg - sorted.first!.weightKg) / Double(dayDiff)
        guard velocity < 0 else { return .wrongDirection }

        let daysNeeded = (current - p.targetWeightKg) / abs(velocity)
        guard daysNeeded.isFinite && daysNeeded > 0 && daysNeeded < 3650 else { return .insufficient }

        return .projected(Calendar.current.date(byAdding: .day, value: Int(daysNeeded.rounded()), to: Date())!)
    }

    private func projectionColor(for date: Date) -> Color {
        guard let p = plan else { return Color("MilestoneColor") }
        let planEnd = Calendar.current.date(byAdding: .day, value: p.duration.days - 1, to: p.startDate)!
        return date <= planEnd ? Color("IntakeColor") : Color("BurnColor")
    }

    private func projectionText(for date: Date) -> String {
        guard let p = plan else { return FitCycleLocalization.string("按近 7 天平均速度计算") }
        let planEnd = Calendar.current.date(byAdding: .day, value: p.duration.days - 1, to: p.startDate)!
        return date <= planEnd
            ? FitCycleLocalization.string("按当前速度有机会按期达成")
            : FitCycleLocalization.string("预计超出计划结束日，建议调整目标或节奏")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "flag.checkered").foregroundStyle(Color("MilestoneColor"))
                Text(FitCycleLocalization.string("预计达成日期"))
                    .fitCycleCardTitle()
            }

            Group {
                switch projectionState {
                case .goalAchieved:
                    HStack(spacing: 10) {
                        Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(Color("IntakeColor"))
                        Text(FitCycleLocalization.string("已达到目标体重")).font(.title3.weight(.semibold)).foregroundStyle(Color("IntakeColor"))
                    }

                case .insufficient:
                    HStack(spacing: 8) {
                        Image(systemName: "calendar.badge.clock").foregroundStyle(.secondary)
                        Text(FitCycleLocalization.string("再记录几天体重数据即可预测")).font(.subheadline).foregroundStyle(.secondary)
                    }

                case .wrongDirection:
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.up.right").foregroundStyle(Color("BurnColor"))
                        Text(FitCycleLocalization.string("当前趋势与目标方向不一致")).font(.subheadline).foregroundStyle(.secondary)
                    }

                case .projected(let date):
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text(formattedDate(date))
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .foregroundStyle(projectionColor(for: date))
                            Spacer()
                        }
                        Text(projectionText(for: date))
                            .font(.caption)
                            .foregroundStyle(projectionColor(for: date))
                    }
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCardFrame()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: FitCycleLayout.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: FitCycleLayout.cardRadius, style: .continuous)
                .strokeBorder(Color("MilestoneColor").opacity(0.35), lineWidth: 1.5)
        )
        .shadow(color: Color("MilestoneColor").opacity(0.10), radius: 6, x: 0, y: 2)
    }

    private func formattedDate(_ date: Date) -> String {
        let cal = Calendar.current
        let includeYear = cal.component(.year, from: date) != cal.component(.year, from: Date())
        return FitCycleLocalization.formattedMonthDay(date, includeYear: includeYear)
    }
}

// MARK: - 3.2 体重趋势（数字卡片）

private struct CycleWeightSummaryCard: View {
    let weights: [WeightEntry]
    let plan:    Plan?

    private var sorted: [WeightEntry] { weights.sorted { $0.date < $1.date } }
    private var currentKg: Double? { sorted.last?.weightKg }

    private var progressFraction: Double {
        guard let p = plan, let current = currentKg else { return 0 }
        let totalLoss = p.startWeightKg - p.targetWeightKg
        guard totalLoss > 0 else { return current <= p.targetWeightKg ? 1.0 : 0.0 }
        return min(max((p.startWeightKg - current) / totalLoss, 0), 1.0)
    }

    private var remainingKg: Double {
        guard let p = plan, let current = currentKg else { return 0 }
        return max(0, current - p.targetWeightKg)
    }

    private var idealWeightToday: Double? {
        guard let p = plan else { return nil }
        let cal       = Calendar.current
        let totalDays = Double(max(1, p.duration.days - 1))
        let passed    = Double(max(0, cal.dateComponents([.day], from: p.startDate, to: Date()).day ?? 0))
        return p.startWeightKg + (p.targetWeightKg - p.startWeightKg) * min(1.0, passed / totalDays)
    }

    private var vsIdealDiff: Double? {
        guard let ideal = idealWeightToday, let current = currentKg else { return nil }
        return current - ideal
    }

    private var progressColor: Color {
        if progressFraction >= 1 { return Color("IntakeColor") }
        if let diff = vsIdealDiff, diff > 1.0 { return Color("BurnColor") }
        return Color("WeightColor")
    }

    private var progressText: String {
        if progressFraction >= 1 { return FitCycleLocalization.string("已达到当前周期目标") }
        guard let diff = vsIdealDiff else { return String(format: FitCycleLocalization.string("距目标还差 %.1f kg · 完成 %.0f%%"), remainingKg, progressFraction * 100) }
        if diff < -0.5 { return String(format: FitCycleLocalization.string("领先理想进度 %.1f kg，别过度压低摄入"), abs(diff)) }
        if diff > 1.0 { return String(format: FitCycleLocalization.string("落后理想进度 %.1f kg，先稳住记录"), diff) }
        return String(format: FitCycleLocalization.string("接近理想进度 · 完成 %.0f%%"), progressFraction * 100)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "scalemass.fill").foregroundStyle(Color("WeightColor"))
                Text(FitCycleLocalization.string("体重趋势"))
                    .fitCycleCardTitle()
            }

            Group {
                if let current = currentKg {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text(String(format: "%.1f", current))
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .foregroundStyle(progressColor)
                            Text("kg").font(.title3.weight(.medium)).foregroundStyle(progressColor.opacity(0.8))
                        }

                        if plan != nil {
                            Text(progressText)
                                .font(.caption).foregroundStyle(progressColor)
                            FitCycleProgressBar(value: progressFraction, tint: progressColor)
                        }

                        if let diff = vsIdealDiff {
                            let ahead  = diff < 0
                            let absStr = String(format: "%.1f", abs(diff))
                            let key = ahead ? "当前比理想进度提前 %@ kg" : "当前比理想进度落后 %@ kg"
                            Text(String(format: FitCycleLocalization.string(key), absStr))
                                .font(.caption)
                                .foregroundStyle(ahead ? Color("IntakeColor") : Color("BurnColor"))
                                .lineLimit(1)
                        }
                    }
                } else {
                    HStack(spacing: 8) {
                        Image(systemName: "scalemass.fill").foregroundStyle(Color("WeightColor").opacity(0.4))
                        Text(FitCycleLocalization.string("记录体重以追踪本周期进度")).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}

// MARK: - 3.2b 周期进度

private struct CycleProgressDaysCard: View {
    let plan: Plan?

    private var progress: (day: Int, total: Int, ratio: Double)? {
        guard let plan else { return nil }
        let cal = Calendar.current
        let passed = max(0, cal.dateComponents([.day], from: plan.startDate, to: Date()).day ?? 0)
        let currentDay = min(plan.duration.days, passed + 1)
        return (currentDay, plan.duration.days, Double(currentDay) / Double(max(1, plan.duration.days)))
    }

    private var feedbackText: String {
        guard let progress else { return "" }
        if progress.ratio >= 0.9 { return FitCycleLocalization.string("周期快结束了，复盘比冲刺更重要") }
        if progress.ratio >= 0.5 { return FitCycleLocalization.string("已经过半，保持稳定比极端更有效") }
        return FitCycleLocalization.string("周期刚展开，先把记录习惯做稳")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "calendar").foregroundStyle(Color("MilestoneColor"))
                Text(FitCycleLocalization.string("周期进度"))
                    .fitCycleCardTitle()
            }

            Group {
                if let progress {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text("\(progress.day)")
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .foregroundStyle(Color("MilestoneColor"))
                            Text(String(format: FitCycleLocalization.string("/ %lld 天"), progress.total))
                                .font(.title3.weight(.medium))
                                .foregroundStyle(.secondary)
                            Spacer()
                        }

                        FitCycleProgressBar(value: progress.ratio, tint: Color("MilestoneColor"))
                        Text(feedbackText)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Text(FitCycleLocalization.string("创建周期后查看进度"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}

// MARK: - 3.2c 目标还差

private struct CycleRemainingGoalCard: View {
    let weights: [WeightEntry]
    let plan:    Plan?

    private var currentWeight: Double? {
        weights.sorted { $0.date < $1.date }.last?.weightKg ?? plan?.startWeightKg
    }

    private var stats: (remainingKg: Double, requiredWeeklyKg: Double, daysLeft: Int)? {
        guard let plan, let currentWeight else { return nil }
        let remaining = max(0, currentWeight - plan.targetWeightKg)
        let cal = Calendar.current
        let end = cal.date(byAdding: .day, value: plan.duration.days - 1, to: plan.startDate)!
        let daysLeft = max(1, cal.dateComponents([.day], from: Date(), to: end).day ?? 1)
        return (remaining, remaining / Double(daysLeft) * 7.0, daysLeft)
    }

    private var statusColor: Color {
        guard let stats else { return Color("WeightColor") }
        if stats.remainingKg <= 0 { return Color("IntakeColor") }
        if stats.requiredWeeklyKg > 1.0 { return Color("BurnColor") }
        if stats.requiredWeeklyKg > 0.6 { return Color("IntakeWarningColor") }
        return Color("WeightColor")
    }

    private var feedbackText: String {
        guard let stats else { return "" }
        if stats.remainingKg <= 0 { return FitCycleLocalization.string("已达到当前周期目标") }
        if stats.requiredWeeklyKg > 1.0 { return FitCycleLocalization.string("所需速度偏快，建议放宽目标或延长周期") }
        if stats.requiredWeeklyKg > 0.6 { return FitCycleLocalization.string("目标有挑战，优先保证蛋白和睡眠") }
        return FitCycleLocalization.string("所需节奏相对温和，可以稳步推进")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "scope").foregroundStyle(Color("WeightColor"))
                Text(FitCycleLocalization.string("目标还差"))
                    .fitCycleCardTitle()
            }

            Group {
                if let stats {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text(String(format: "%.1f", stats.remainingKg))
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .foregroundStyle(statusColor)
                            Text("kg")
                                .font(.title3.weight(.medium))
                                .foregroundStyle(.secondary)
                            Spacer()
                        }

                        if stats.remainingKg <= 0 {
                            Text(FitCycleLocalization.string("已达到当前周期目标"))
                                .font(.caption)
                                .foregroundStyle(Color("IntakeColor"))
                        } else {
                            Text(String(format: FitCycleLocalization.string("%@ · 剩余 %d 天"), feedbackText, stats.daysLeft))
                                .font(.caption)
                                .foregroundStyle(statusColor)
                                .lineLimit(1)
                        }
                    }
                } else {
                    Text(FitCycleLocalization.string("创建周期后查看剩余目标"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}

// MARK: - 3.3 每日平均缺口（数字卡片，替换原柱状图）

private struct CycleDailyDeficitCard: View {
    let food:             [FoodEntry]
    let recentDailyBurns: [Date: Double]
    let computedTDEE:     Double
    let intakeLimit:      Double

    private var byDay: [Date: [FoodEntry]] {
        Dictionary(grouping: food) { Calendar.current.startOfDay(for: $0.date) }
    }

    private var avgDailyDeficit: Double? {
        guard !byDay.isEmpty else { return nil }
        let total = byDay.reduce(0.0) { sum, pair in
            let intake = pair.value.reduce(0.0) { $0 + $1.kcal }
            let burn   = recentDailyBurns[pair.key] ?? computedTDEE
            return sum + (burn - intake)
        }
        return total / Double(byDay.count)
    }

    private var weeklyKg: Double? {
        guard let avg = avgDailyDeficit else { return nil }
        return avg * 7.0 / 7700.0
    }

    private var onGoalCount: Int {
        let limit = intakeLimit > 0 ? intakeLimit * 1.05 : Double.infinity
        return byDay.filter { $0.value.reduce(0.0) { $0 + $1.kcal } <= limit }.count
    }

    private var statusColor: Color {
        guard let avg = avgDailyDeficit else { return Color("BurnColor") }
        if avg >= 900 { return Color("IntakeWarningColor") }
        if avg >= 250 { return Color("IntakeColor") }
        if avg >= 0 { return Color("IntakeWarningColor") }
        return Color("BurnColor")
    }

    private var feedbackText: String {
        guard let avg = avgDailyDeficit else { return "" }
        if avg >= 900 { return FitCycleLocalization.string("缺口偏大，避免用极端方式冲刺") }
        if avg >= 250 { return FitCycleLocalization.string("缺口稳定，周期节奏健康") }
        if avg >= 0 { return FitCycleLocalization.string("缺口偏小，继续细化饮食记录") }
        return FitCycleLocalization.string("当前为平均盈余，先找回预算节奏")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "flame").foregroundStyle(Color("BurnColor"))
                Text(FitCycleLocalization.string("每日平均缺口"))
                    .fitCycleCardTitle()
            }

            Group {
                if let avg = avgDailyDeficit {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text(String(format: "%.0f", avg))
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .foregroundStyle(statusColor)
                            Text(FitCycleLocalization.string("kcal/天"))
                                .font(.title3.weight(.medium))
                                .foregroundStyle(.secondary)
                            Spacer()
                        }

                        if let wk = weeklyKg {
                            Text(wk > 0
                                ? String(format: FitCycleLocalization.string("约相当于每周减脂 %.2f kg"), wk)
                                 : String(format: FitCycleLocalization.string("约相当于每周增脂 %.2f kg"), abs(wk)))
                                .font(.caption).foregroundStyle(.secondary)
                                .lineLimit(1)
                        }

                        if !byDay.isEmpty {
                            Text(String(format: FitCycleLocalization.string("本周期达标 %lld / %lld 天"), onGoalCount, byDay.count))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Text(feedbackText)
                            .font(.caption)
                            .foregroundStyle(statusColor)
                            .lineLimit(1)
                    }
                } else {
                    Text(FitCycleLocalization.string("暂无本周期饮食记录")).font(.subheadline).foregroundStyle(.secondary)
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}

// MARK: - 3.3b 累计缺口

private struct CycleCalorieBankCard: View {
    let food:             [FoodEntry]
    let recentDailyBurns: [Date: Double]
    let computedTDEE:     Double

    private var deficitBank: Double? {
        let cal = Calendar.current
        let byDay = Dictionary(grouping: food) { cal.startOfDay(for: $0.date) }
        guard !byDay.isEmpty else { return nil }
        return byDay.reduce(0.0) { sum, pair in
            let intake = pair.value.reduce(0.0) { $0 + $1.kcal }
            let burn = recentDailyBurns[pair.key] ?? computedTDEE
            return sum + burn - intake
        }
    }

    private var fatEquivalentKg: Double? {
        guard let deficitBank else { return nil }
        return deficitBank / 7700.0
    }

    private var statusColor: Color {
        guard let deficitBank else { return Color("BurnColor") }
        if deficitBank >= 7000 { return Color("IntakeColor") }
        if deficitBank >= 0 { return Color("BurnColor") }
        return Color("BurnColor")
    }

    private var feedbackText: String {
        guard let deficitBank else { return "" }
        if deficitBank >= 7000 { return FitCycleLocalization.string("累计成果明显，继续保持而不是加码") }
        if deficitBank >= 0 { return FitCycleLocalization.string("已经积累正缺口，稳定最重要") }
        return FitCycleLocalization.string("当前累计超支，后面几天回到预算即可")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "chart.line.uptrend.xyaxis").foregroundStyle(Color("BurnColor"))
                Text(FitCycleLocalization.string("累计缺口"))
                    .fitCycleCardTitle()
            }

            Group {
                if let deficitBank, let fatEquivalentKg {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text(String(format: "%.0f", deficitBank))
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .foregroundStyle(statusColor)
                            Text("kcal")
                                .font(.title3.weight(.medium))
                                .foregroundStyle(.secondary)
                            Spacer()
                        }
                        Text(fatEquivalentKg >= 0
                             ? String(format: FitCycleLocalization.string("约等于 %.2f kg 脂肪能量"), fatEquivalentKg)
                             : String(format: FitCycleLocalization.string("本周期累计超支约 %.0f kcal"), abs(deficitBank)))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        Text(feedbackText)
                            .font(.caption)
                            .foregroundStyle(statusColor)
                            .lineLimit(1)
                    }
                } else {
                    Text(FitCycleLocalization.string("记录饮食后查看本周期累计缺口"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}

// MARK: - 3.3c 蛋白均值

private struct CycleProteinAverageCard: View {
    let food: [FoodEntry]

    private var days: Int {
        Set(food.map { Calendar.current.startOfDay(for: $0.date) }).count
    }

    private var avgProtein: Double {
        guard days > 0 else { return 0 }
        return food.reduce(0.0) { $0 + $1.protein } / Double(days)
    }

    private var bestDayProtein: Double {
        let byDay = Dictionary(grouping: food) { Calendar.current.startOfDay(for: $0.date) }
        return byDay.values
            .map { $0.reduce(0.0) { $0 + $1.protein } }
            .max() ?? 0
    }

    private var proteinColor: Color {
        if avgProtein >= 80 { return Color("IntakeColor") }
        if avgProtein >= 50 { return Color("IntakeWarningColor") }
        return Color("BurnColor")
    }

    private var feedbackText: String {
        if avgProtein >= 80 { return FitCycleLocalization.string("蛋白摄入较稳，有助于保留肌肉") }
        if avgProtein >= 50 { return FitCycleLocalization.string("蛋白还可以，再稳定一点会更好") }
        return FitCycleLocalization.string("蛋白偏低，优先补足鱼肉蛋奶豆")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "dumbbell.fill").foregroundStyle(Color("IntakeColor"))
                Text(FitCycleLocalization.string("蛋白均值"))
                    .fitCycleCardTitle()
            }

            Group {
                if days > 0 {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text("\(Int(avgProtein.rounded()))")
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .foregroundStyle(proteinColor)
                            Text(FitCycleLocalization.string("g/天"))
                                .font(.title3.weight(.medium))
                                .foregroundStyle(proteinColor.opacity(0.8))
                            Spacer()
                        }
                        Text(String(format: FitCycleLocalization.string("单日最高 %lld g · 基于 %lld 天饮食"), Int(bestDayProtein.rounded()), days))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        Text(feedbackText)
                            .font(.caption)
                            .foregroundStyle(proteinColor)
                            .lineLimit(1)
                    }
                } else {
                    Text(FitCycleLocalization.string("记录饮食后查看蛋白摄入"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}

// MARK: - 3.4 每次体重变化（数字卡片）

private struct CycleWeightDeltaCard: View {
    let weights: [WeightEntry]

    private var sorted: [WeightEntry] { weights.sorted { $0.date < $1.date } }

    private var latestDelta: Double? {
        guard sorted.count >= 2 else { return nil }
        return sorted[sorted.count - 1].weightKg - sorted[sorted.count - 2].weightKg
    }

    private var avgDailyDeltaLast7: Double? {
        let sevenDaysAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date())!
        let recent = sorted.filter { $0.date >= sevenDaysAgo }
        guard recent.count >= 2 else { return nil }
        let daySpan = Double(max(1,
            Calendar.current.dateComponents([.day], from: recent.first!.date, to: recent.last!.date).day ?? 1))
        return (recent.last!.weightKg - recent.first!.weightKg) / daySpan
    }

    private var deltaColor: Color {
        guard let delta = latestDelta else { return Color("WeightColor") }
        if delta < -0.05 { return Color("WeightColor") }
        if delta > 0.5 { return Color("BurnColor") }
        if delta > 0.05 { return Color("IntakeWarningColor") }
        return .secondary
    }

    private var feedbackText: String {
        guard let delta = latestDelta else { return "" }
        if delta < -0.05 { return FitCycleLocalization.string("下降很好，但继续关注 7 天均值") }
        if delta > 0.5 { return FitCycleLocalization.string("单次上涨较多，先排查盐分、睡眠和漏记") }
        if delta > 0.05 { return FitCycleLocalization.string("小幅上涨常见，别用一天否定趋势") }
        return FitCycleLocalization.string("基本持平，继续按周期观察")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "arrow.up.arrow.down").foregroundStyle(Color("WeightColor"))
                Text(FitCycleLocalization.string("每次变化"))
                    .fitCycleCardTitle()
            }

            Group {
                if let delta = latestDelta {
                    VStack(alignment: .leading, spacing: 7) {
                        let sign = delta <= 0 ? "" : "+"
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text(String(format: "%@%.1f", sign, delta))
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .foregroundStyle(deltaColor)
                            Text("kg").font(.title3.weight(.medium)).foregroundStyle(.secondary)
                        }

                        if let avg = avgDailyDeltaLast7 {
                            let avgSign = avg <= 0 ? "" : "+"
                            Text(String(format: FitCycleLocalization.string("相比上次记录 · 近7天日均 %@%.2f kg"), avgSign, avg))
                                .font(.caption).foregroundStyle(.secondary)
                                .lineLimit(1)
                        } else {
                            Text(FitCycleLocalization.string("相比上次记录的变化"))
                                .font(.caption).foregroundStyle(.secondary)
                        }

                        Text(FitCycleLocalization.string("小幅波动属正常现象，关注整体下降趋势"))
                            .font(.caption).foregroundStyle(.tertiary)
                            .lineLimit(1)
                        Text(feedbackText)
                            .font(.caption).foregroundStyle(deltaColor)
                            .lineLimit(1)
                    }
                } else {
                    Text(FitCycleLocalization.string(sorted.isEmpty ? "暂无体重记录" : "再记录一次体重以查看变化"))
                        .font(.subheadline).foregroundStyle(.secondary)
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}

// MARK: - 3.5 运动记录统计

private struct ExerciseStatsCard: View {
    let exercises: [ExerciseEntry]

    private var totalMinutes: Int {
        Int(exercises.reduce(0.0) { $0 + $1.durationMinutes })
    }

    private var totalKcal: Double {
        exercises.reduce(0.0) { $0 + $1.kcal }
    }

    private var topTypes: [(name: String, minutes: Int)] {
        var grouped: [String: Double] = [:]
        for e in exercises { grouped[e.displayName, default: 0.0] += e.durationMinutes }
        return grouped.map { (name: $0.key, minutes: Int($0.value)) }
            .sorted { $0.minutes > $1.minutes }
            .prefix(5).map { $0 }
    }

    private var activeDays: Int {
        Set(exercises.map { Calendar.current.startOfDay(for: $0.date) }).count
    }

    private var exerciseColor: Color {
        if activeDays >= 6 { return Color("IntakeColor") }
        if activeDays >= 3 { return Color("IntakeWarningColor") }
        return Color("BurnColor")
    }

    private var feedbackText: String {
        if activeDays >= 6 { return FitCycleLocalization.string("本周期运动很稳定，注意恢复") }
        if activeDays >= 3 { return FitCycleLocalization.string("运动习惯正在形成，继续保持") }
        return FitCycleLocalization.string("运动记录偏少，先补一次轻量活动")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "figure.run").foregroundStyle(Color("BurnColor"))
                Text(FitCycleLocalization.string("运动记录"))
                    .fitCycleCardTitle()
            }

            Group {
                if exercises.isEmpty {
                    HStack(spacing: 8) {
                        Image(systemName: "figure.run").foregroundStyle(Color("BurnColor").opacity(0.4))
                        Text(FitCycleLocalization.string("本周期暂无运动记录")).font(.subheadline).foregroundStyle(.secondary)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text("\(totalMinutes)")
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .foregroundStyle(exerciseColor)
                            Text(FitCycleLocalization.string("分钟")).font(.title3.weight(.medium)).foregroundStyle(exerciseColor.opacity(0.8))
                            Spacer()
                            Text(String(format: "%.0f kcal", totalKcal))
                                .font(.subheadline.weight(.medium).monospacedDigit())
                                .foregroundStyle(.secondary)
                        }

                        if !topTypes.isEmpty {
                            Text(topTypes.map { String(format: FitCycleLocalization.string("%@ %lld分钟"), $0.name, $0.minutes) }.joined(separator: " · "))
                                .font(.caption).foregroundStyle(.secondary).lineLimit(2)
                        }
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

// MARK: - 4.1 本周打卡条

private struct WeeklyCheckInCard: View {
    let allFood:     [FoodEntry]
    let allExercise: [ExerciseEntry]

    private var weekDays: [Date] {
        let cal     = Calendar.current
        let today   = cal.startOfDay(for: Date())
        let weekday = cal.component(.weekday, from: today)
        let monday  = cal.date(byAdding: .day, value: -((weekday + 5) % 7), to: today)!
        return (0..<7).map { cal.date(byAdding: .day, value: $0, to: monday)! }
    }

    private var daysWithEntries: Set<Date> {
        let cal = Calendar.current
        var days = Set<Date>()
        for f in allFood     { days.insert(cal.startOfDay(for: f.date)) }
        for e in allExercise { days.insert(cal.startOfDay(for: e.date)) }
        return days
    }

    private var streak: Int {
        let cal   = Calendar.current
        let days  = daysWithEntries
        var today = cal.startOfDay(for: Date())
        if !days.contains(today) { today = cal.date(byAdding: .day, value: -1, to: today)! }
        var count = 0
        var cursor = today
        while days.contains(cursor) {
            count  += 1
            cursor  = cal.date(byAdding: .day, value: -1, to: cursor)!
        }
        return count
    }

    private var streakColor: Color {
        if streak >= 7 { return Color("MilestoneColor") }
        if streak >= 3 { return Color("IntakeColor") }
        return Color("IntakeWarningColor")
    }

    private func weekdayLabel(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = FitCycleLocalization.preferredLocale
        formatter.setLocalizedDateFormatFromTemplate("EEE")
        return formatter.string(from: date)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "calendar.badge.checkmark").foregroundStyle(Color("IntakeColor"))
                Text(FitCycleLocalization.string("本周打卡"))
                    .fitCycleCardTitle()
            }

            VStack(alignment: .leading, spacing: 8) {
                let days    = weekDays
                let entries = daysWithEntries
                let today   = Calendar.current.startOfDay(for: Date())

                HStack(spacing: 0) {
                    ForEach(0..<7, id: \.self) { i in
                        let day      = days[i]
                        let checked  = entries.contains(day)
                        let isFuture = day > today
                        VStack(spacing: 6) {
                            Text(weekdayLabel(for: day)).font(.caption2).foregroundStyle(.secondary)
                            ZStack {
                                Circle().fill(checked ? Color("IntakeColor") : Color(.systemFill)).frame(width: 32, height: 32)
                                if checked {
                                    Image(systemName: "checkmark").font(.caption.weight(.bold)).foregroundStyle(.white)
                                }
                            }
                            .opacity(isFuture ? 0.3 : 1.0)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }

                if streak > 0 {
                    Text(streak >= 3
                         ? String(format: FitCycleLocalization.string("连续打卡 %lld 天，记录节奏很好"), streak)
                         : String(format: FitCycleLocalization.string("连续打卡 %lld 天，继续接上"), streak))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(streakColor)
                } else {
                    Text(FitCycleLocalization.string("今天记录饮食或运动，开始连续打卡")).font(.caption).foregroundStyle(.secondary)
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}

// MARK: - 4.2 本周期最佳一天

private struct BestDayCard: View {
    let date:    Date
    let deficit: Double

    private var dateLabel: String {
        FitCycleLocalization.formattedMonthDay(date)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "star.fill").foregroundStyle(Color("MilestoneColor"))
                Text(FitCycleLocalization.string("本周期最佳一天"))
                    .fitCycleCardTitle()
            }

            VStack(alignment: .leading, spacing: 7) {
                HStack(alignment: .lastTextBaseline, spacing: 4) {
                    Text(String(format: "%.0f", deficit))
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .foregroundStyle(Color("IntakeColor"))
                    Text(FitCycleLocalization.string("kcal 缺口")).font(.title3.weight(.medium)).foregroundStyle(.secondary)
                }

                Text(String(format: FitCycleLocalization.string("%@ · 本周期最佳表现"), dateLabel)).font(.caption).foregroundStyle(.secondary)
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}
