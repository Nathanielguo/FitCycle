import SwiftUI

// MARK: - Month View Container

struct TrendsMonthView: View {
    let plan:             Plan?
    let profile:          UserProfile?
    let allFood:          [FoodEntry]
    let allWeights:       [WeightEntry]
    let allExercise:      [ExerciseEntry]
    let recentDailyBurns: [Date: Double]
    let computedTDEE:     Double
    let intakeLimit:      Double

    @State private var isEditingDashboard = false
    @State private var draftOrder: [String] = []
    @State private var draftRemoved: Set<String> = []

    private var monthStart: Date {
        Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: Date()))!
    }

    private var monthFood: [FoodEntry] {
        allFood.filter { $0.date >= monthStart }
    }

    private var monthWeights: [WeightEntry] {
        allWeights.filter { $0.date >= monthStart }.sorted { $0.date < $1.date }
    }

    private var monthExercise: [ExerciseEntry] {
        allExercise.filter { $0.date >= monthStart }
    }

    private var defaultOrder: [String] { dashboardItems.map(\.id) }

    private var dashboardItems: [TrendDashboardItem] {
        [
            .init(id: "weight", title: "本月体重变化", systemImage: "scalemass", tint: Color("WeightColor")),
            .init(id: "bmi", title: "本月 BMI", systemImage: "person.text.rectangle.fill", tint: Color("BMIColor")),
            .init(id: "deficit", title: "本月平均每日缺口", systemImage: "flame", tint: Color("BurnColor")),
            .init(id: "intake", title: "本月平均摄入", systemImage: "fork.knife", tint: Color("IntakeColor")),
            .init(id: "balance", title: "目标完成度", systemImage: "gauge.with.dots.needle.bottom.50percent", tint: Color("TrendBlueColor")),
            .init(id: "nutrition", title: "饮食结构", systemImage: "chart.pie.fill", tint: Color("TrendTealColor")),
            .init(id: "goal", title: "本月达标率", systemImage: "target", tint: Color("MilestoneColor")),
            .init(id: "streak", title: "最长连续达标", systemImage: "flame.fill", tint: Color("TrendOrangeColor")),
            .init(id: "exerciseFrequency", title: "运动频率", systemImage: "figure.run", tint: Color("BurnColor")),
            .init(id: "exercise", title: "运动总览", systemImage: "bolt.heart.fill", tint: Color("BurnColor")),
            .init(id: "lowestWeight", title: "本月最低体重", systemImage: "arrow.down.circle.fill", tint: Color("WeightColor"))
        ]
    }

    private var activeOrder: [String] {
        isEditingDashboard ? draftOrder : TrendDashboardPreferences.order(for: .month, defaults: defaultOrder)
    }

    private var activeRemoved: Set<String> {
        isEditingDashboard ? draftRemoved : TrendDashboardPreferences.removed(for: .month, defaults: defaultOrder)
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
        case "weight":
            MonthWeightChangeCard(weights: monthWeights)
        case "bmi":
            TrendBMICard(
                title: "本月 BMI",
                weights: monthWeights,
                profile: profile,
                targetWeightKg: plan?.targetWeightKg,
                emptyText: "记录本月体重后查看 BMI"
            )
        case "deficit":
            MonthDeficitCard(food: monthFood, recentDailyBurns: recentDailyBurns, computedTDEE: computedTDEE)
        case "intake":
            MonthAvgIntakeCard(food: monthFood, intakeLimit: intakeLimit)
        case "balance":
            MonthCalorieBalanceCard(food: monthFood, intakeLimit: intakeLimit)
        case "nutrition":
            MonthNutritionBalanceCard(food: monthFood)
        case "goal":
            MonthGoalRingCard(food: monthFood, intakeLimit: intakeLimit)
        case "streak":
            MonthStreakCard(food: monthFood, intakeLimit: intakeLimit)
        case "exerciseFrequency":
            MonthExerciseFrequencyCard(exercises: monthExercise)
        case "exercise":
            MonthExerciseCard(exercises: monthExercise)
        case "lowestWeight":
            MonthLowestWeightCard(weights: monthWeights)
        default:
            EmptyView()
        }
    }

    private func startEditing() {
        draftOrder = TrendDashboardPreferences.order(for: .month, defaults: defaultOrder)
        draftRemoved = TrendDashboardPreferences.removed(for: .month, defaults: defaultOrder)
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
        TrendDashboardPreferences.save(scope: .month, order: draftOrder, removed: draftRemoved)
        withAnimation(.smooth(duration: 0.22)) {
            isEditingDashboard = false
        }
    }

    private func resetDashboard() {
        TrendDashboardPreferences.reset(scope: .month)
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

// MARK: - 2.1 本月体重变化

private struct MonthWeightChangeCard: View {
    let weights: [WeightEntry]

    private var delta: Double? {
        guard weights.count >= 2 else { return nil }
        return weights.last!.weightKg - weights.first!.weightKg
    }

    private var weeklyLossRate: Double? {
        guard let d = delta, d < 0, let first = weights.first else { return nil }
        let days = max(1, Calendar.current.dateComponents([.day], from: first.date, to: Date()).day ?? 1)
        return abs(d) / (Double(days) / 7.0)
    }

    private var deltaColor: Color {
        guard let d = delta else { return Color("WeightColor") }
        if d < -0.05 { return Color("WeightColor") }
        if d > 0.05 { return Color("TrendRedColor") }
        return Color(.secondaryLabel)
    }

    private var feedbackText: String {
        guard let d = delta else { return "" }
        if let rate = weeklyLossRate, rate > 1.0 {
            return FitCycleLocalization.string("减重速度较快，注意蛋白质和恢复")
        }
        if d < -0.05 {
            return FitCycleLocalization.string("本月趋势向下，继续保持当前节奏")
        }
        if d > 0.05 {
            return FitCycleLocalization.string("体重有回升，优先看连续记录和平均摄入")
        }
        return FitCycleLocalization.string("体重基本稳定，继续积累记录观察趋势")
    }

    private var feedbackColor: Color {
        guard let d = delta else { return .secondary }
        if let rate = weeklyLossRate, rate > 1.0 { return Color("TrendOrangeColor") }
        if d < -0.05 { return Color("IntakeColor") }
        if d > 0.05 { return Color("TrendRedColor") }
        return .secondary
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "scalemass").foregroundStyle(deltaColor)
                Text(FitCycleLocalization.string("本月体重变化"))
                    .fitCycleCardTitle()
            }

            Group {
                if let d = delta {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text(d < 0
                                 ? String(format: "%.1f", d)
                                 : String(format: "+%.1f", d))
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .foregroundStyle(deltaColor)
                            Text("kg")
                                .font(.title3.weight(.medium))
                                .foregroundStyle(deltaColor.opacity(0.8))
                            Spacer()
                        }

                        Text(String(format: "%.1f kg → %.1f kg", weights.first!.weightKg, weights.last!.weightKg))
                            .font(.caption).foregroundStyle(.secondary)

                        Text(feedbackText)
                            .font(.caption)
                            .foregroundStyle(feedbackColor)
                            .lineLimit(1)
                    }
                } else {
                    HStack(spacing: 8) {
                        Image(systemName: "scalemass.fill").foregroundStyle(Color("WeightColor").opacity(0.5))
                        Text(FitCycleLocalization.string("记录更多体重数据以查看本月变化"))
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}

// MARK: - 2.2 本月平均每日缺口

private struct MonthDeficitCard: View {
    let food:             [FoodEntry]
    let recentDailyBurns: [Date: Double]
    let computedTDEE:     Double

    private var avgDailyDeficit: Double? {
        let cal = Calendar.current
        let byDay = Dictionary(grouping: food) { cal.startOfDay(for: $0.date) }
        guard !byDay.isEmpty else { return nil }
        var total = 0.0
        for (day, entries) in byDay {
            let intake = entries.reduce(0.0) { $0 + $1.kcal }
            let burn   = recentDailyBurns[day] ?? computedTDEE
            total += (burn - intake)
        }
        return total / Double(byDay.count)
    }

    private var weeklyKg: Double? {
        guard let avg = avgDailyDeficit else { return nil }
        return avg * 7.0 / 7700.0
    }

    private var statusColor: Color {
        guard let avg = avgDailyDeficit else { return Color("TrendOrangeColor") }
        if avg >= 900 { return Color("TrendOrangeColor") }
        if avg >= 250 { return Color("IntakeColor") }
        if avg >= 0 { return Color("TrendBlueColor") }
        return Color("TrendRedColor")
    }

    private var feedbackText: String {
        guard let avg = avgDailyDeficit else { return "" }
        if avg >= 900 { return FitCycleLocalization.string("缺口偏大，避免长期过低摄入") }
        if avg >= 250 { return FitCycleLocalization.string("本月缺口稳定，节奏比较健康") }
        if avg >= 0 { return FitCycleLocalization.string("缺口较小，可以从晚餐或零食微调") }
        return FitCycleLocalization.string("平均为热量盈余，建议先恢复记录和预算感")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "flame").foregroundStyle(statusColor)
                Text(FitCycleLocalization.string("本月平均每日缺口"))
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
                                .foregroundStyle(statusColor.opacity(0.8))
                            Spacer()
                        }

                        if let wk = weeklyKg {
                            Text(wk > 0
                                 ? String(format: FitCycleLocalization.string("约相当于每周减脂 %.2f kg"), wk)
                                 : String(format: FitCycleLocalization.string("约相当于每周增脂 %.2f kg"), abs(wk)))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Text(feedbackText)
                            .font(.caption)
                            .foregroundStyle(statusColor)
                            .lineLimit(1)
                    }
                } else {
                    Text(FitCycleLocalization.string("暂无本月饮食记录")).font(.subheadline).foregroundStyle(.secondary)
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}

// MARK: - 2.2b 本月平均摄入

private struct MonthAvgIntakeCard: View {
    let food: [FoodEntry]
    let intakeLimit: Double

    private var stats: (avg: Double, days: Int)? {
        let cal   = Calendar.current
        let byDay = Dictionary(grouping: food) { cal.startOfDay(for: $0.date) }
        guard !byDay.isEmpty else { return nil }
        let total = byDay.values.reduce(0.0) { $0 + $1.reduce(0.0) { $0 + $1.kcal } }
        return (total / Double(byDay.count), byDay.count)
    }

    private var statusColor: Color {
        guard let s = stats, intakeLimit > 0 else { return Color("IntakeColor") }
        if s.avg <= intakeLimit * 0.75 { return Color("TrendOrangeColor") }
        if s.avg <= intakeLimit { return Color("IntakeColor") }
        if s.avg <= intakeLimit * 1.10 { return Color("TrendBlueColor") }
        return Color("TrendRedColor")
    }

    private var feedbackText: String {
        guard let s = stats, intakeLimit > 0 else {
            return String(format: FitCycleLocalization.string("基于 %lld 天记录"), stats?.days ?? 0)
        }
        if s.avg <= intakeLimit * 0.75 { return FitCycleLocalization.string("平均摄入偏低，注意饱腹感和蛋白质") }
        if s.avg <= intakeLimit { return FitCycleLocalization.string("平均摄入在预算内，继续保持") }
        if s.avg <= intakeLimit * 1.10 { return FitCycleLocalization.string("略高于预算，小幅调整即可") }
        return FitCycleLocalization.string("明显高于预算，建议先找出高热量来源")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "fork.knife").foregroundStyle(statusColor)
                Text(FitCycleLocalization.string("本月平均摄入"))
                    .fitCycleCardTitle()
            }

            Group {
                if let s = stats {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text(String(format: "%.0f", s.avg))
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .foregroundStyle(statusColor)
                            Text(FitCycleLocalization.string("kcal/天"))
                                .font(.title3.weight(.medium))
                                .foregroundStyle(statusColor.opacity(0.8))
                            Spacer()
                        }
                        Text(feedbackText).font(.caption).foregroundStyle(statusColor)
                    }
                } else {
                    Text(FitCycleLocalization.string("暂无本月饮食记录")).font(.subheadline).foregroundStyle(.secondary)
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}

// MARK: - 2.2c 本月热量余额

private struct MonthCalorieBalanceCard: View {
    let food:        [FoodEntry]
    let intakeLimit: Double

    private var elapsedDays: Int {
        let cal = Calendar.current
        let start = cal.date(from: cal.dateComponents([.year, .month], from: Date()))!
        return max(1, (cal.dateComponents([.day], from: start, to: Date()).day ?? 0) + 1)
    }

    private var balance: Double? {
        guard intakeLimit > 0 else { return nil }
        let totalIntake = food.reduce(0.0) { $0 + $1.kcal }
        return intakeLimit * Double(elapsedDays) - totalIntake
    }

    private var avgDailyBalance: Double? {
        guard let balance else { return nil }
        return balance / Double(elapsedDays)
    }

    private var statusColor: Color {
        guard let avg = avgDailyBalance else { return Color("TrendBlueColor") }
        if avg > intakeLimit * 0.25 { return Color("TrendOrangeColor") }
        if avg >= 0 { return Color("TrendBlueColor") }
        return Color("TrendRedColor")
    }

    private var feedbackText: String {
        guard let avg = avgDailyBalance else { return "" }
        if avg > intakeLimit * 0.25 { return FitCycleLocalization.string("余额很多，确认不是漏记或吃得过少") }
        if avg >= 0 { return FitCycleLocalization.string("按当前预算仍有余量") }
        return FitCycleLocalization.string("本月已超过累计预算，后面几天稳住即可")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "banknote.fill").foregroundStyle(statusColor)
                Text(FitCycleLocalization.string("本月热量余额"))
                    .fitCycleCardTitle()
            }

            Group {
                if let balance {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text(String(format: "%.0f", balance))
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .foregroundStyle(statusColor)
                            Text("kcal")
                                .font(.title3.weight(.medium))
                                .foregroundStyle(statusColor.opacity(0.8))
                            Spacer()
                        }

                        Text(feedbackText)
                            .font(.caption)
                            .foregroundStyle(statusColor)
                    }
                } else {
                    Text(FitCycleLocalization.string("创建周期后可查看热量余额"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}

// MARK: - 2.2d 本月饮食结构

private struct MonthNutritionBalanceCard: View {
    let food: [FoodEntry]

    private var days: Int {
        Set(food.map { Calendar.current.startOfDay(for: $0.date) }).count
    }

    private var avgProtein: Double {
        guard days > 0 else { return 0 }
        return food.reduce(0.0) { $0 + $1.protein } / Double(days)
    }

    private var macroRatioText: String {
        let proteinKcal = food.reduce(0.0) { $0 + $1.protein } * 4
        let carbsKcal = food.reduce(0.0) { $0 + $1.carbs } * 4
        let fatKcal = food.reduce(0.0) { $0 + $1.fat } * 9
        let total = proteinKcal + carbsKcal + fatKcal
        guard total > 0 else { return FitCycleLocalization.string("暂无宏量营养数据") }
        let protein = Int((proteinKcal / total * 100).rounded())
        let carbs = Int((carbsKcal / total * 100).rounded())
        let fat = max(0, 100 - protein - carbs)
        return String(format: FitCycleLocalization.string("蛋白 %lld%% · 碳水 %lld%% · 脂肪 %lld%%"), protein, carbs, fat)
    }

    private var proteinColor: Color {
        if avgProtein >= 80 { return Color("TrendMintColor") }
        if avgProtein >= 50 { return Color("TrendOrangeColor") }
        return Color("TrendRedColor")
    }

    private var feedbackText: String {
        if avgProtein >= 80 { return FitCycleLocalization.string("蛋白摄入较稳，有助于保留肌肉") }
        if avgProtein >= 50 { return FitCycleLocalization.string("蛋白基本覆盖，可继续提高优质蛋白") }
        return FitCycleLocalization.string("蛋白偏低，减脂期建议优先补足")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "leaf.fill").foregroundStyle(proteinColor)
                Text(FitCycleLocalization.string("本月饮食结构"))
                    .fitCycleCardTitle()
            }

            Group {
                if days > 0 {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text("\(Int(avgProtein.rounded()))")
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .foregroundStyle(proteinColor)
                            Text(FitCycleLocalization.string("g 蛋白/天"))
                                .font(.title3.weight(.medium))
                                .foregroundStyle(proteinColor.opacity(0.8))
                            Spacer()
                        }
                        Text(macroRatioText)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        Text(feedbackText)
                            .font(.caption)
                            .foregroundStyle(proteinColor)
                            .lineLimit(1)
                    }
                } else {
                    Text(FitCycleLocalization.string("记录饮食后查看蛋白与宏量比例"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}

// MARK: - 2.3 本月达标率环形图

private struct MonthGoalRingCard: View {
    let food:        [FoodEntry]
    let intakeLimit: Double

    @State private var displayed: Double = 0

    private var stats: (onGoal: Int, elapsed: Int) {
        let cal     = Calendar.current
        let start   = cal.date(from: cal.dateComponents([.year, .month], from: Date()))!
        let elapsed = (cal.dateComponents([.day], from: start, to: Date()).day ?? 0) + 1
        let limit   = intakeLimit > 0 ? intakeLimit * 1.05 : Double.infinity

        let byDay = Dictionary(grouping: food) { cal.startOfDay(for: $0.date) }
        var onGoal = 0
        for (_, entries) in byDay where entries.reduce(0.0, { $0 + $1.kcal }) <= limit {
            onGoal += 1
        }
        return (onGoal, elapsed)
    }

    private var ratio: Double {
        stats.elapsed > 0 ? Double(stats.onGoal) / Double(stats.elapsed) : 0
    }

    private var ringColor: Color {
        if displayed >= 0.8 { return Color("IntakeColor") }
        if displayed >= 0.5 { return Color("TrendOrangeColor") }
        return Color("TrendRedColor")
    }

    private var ratioColor: Color {
        if ratio >= 0.8 { return Color("IntakeColor") }
        if ratio >= 0.5 { return Color("TrendOrangeColor") }
        return Color("TrendRedColor")
    }

    private var feedbackText: String {
        if ratio >= 0.8 { return FitCycleLocalization.string("达标率很好，继续保持稳定节奏") }
        if ratio >= 0.5 { return FitCycleLocalization.string("已经有一半以上达标，继续拉高稳定性") }
        return FitCycleLocalization.string("达标天数偏少，先从今天这一餐开始")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "target").foregroundStyle(ratioColor)
                Text(FitCycleLocalization.string("本月达标率"))
                    .fitCycleCardTitle()
            }

            HStack(spacing: 18) {
                ZStack {
                    Circle()
                        .stroke(Color(.systemFill), style: StrokeStyle(lineWidth: 12, lineCap: .round))
                    Circle()
                        .trim(from: 0, to: CGFloat(displayed))
                        .stroke(ringColor, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 1) {
                        Text("\(stats.onGoal)")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundStyle(ringColor)
                        Text("/\(stats.elapsed)")
                            .font(.caption2).foregroundStyle(.secondary)
                    }
                }
                .frame(width: 82, height: 82)

                VStack(alignment: .leading, spacing: 6) {
                    Text(String(format: FitCycleLocalization.string("%lld 天达标"), stats.onGoal)).font(.subheadline.weight(.medium))
                    Text(String(format: FitCycleLocalization.string("本月共 %lld 天"), stats.elapsed)).font(.caption).foregroundStyle(.secondary)
                    if stats.elapsed > 0 {
                        Text(String(format: FitCycleLocalization.string("完成率 %.0f%%"), ratio * 100))
                            .font(.title3.weight(.bold).monospacedDigit())
                            .foregroundStyle(ringColor)
                        Text(feedbackText)
                            .font(.caption)
                            .foregroundStyle(ringColor)
                            .lineLimit(1)
                    }
                }
                Spacer()
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
        .onAppear { withAnimation(.easeOut(duration: 0.9)) { displayed = ratio } }
        .onChange(of: ratio) { _, v in withAnimation(.easeInOut(duration: 0.5)) { displayed = v } }
    }
}

// MARK: - 2.4 本月最长连续达标

private struct MonthStreakCard: View {
    let food:        [FoodEntry]
    let intakeLimit: Double

    private var maxStreak: Int {
        let cal   = Calendar.current
        let start = cal.date(from: cal.dateComponents([.year, .month], from: Date()))!
        let today = cal.startOfDay(for: Date())
        let limit = intakeLimit > 0 ? intakeLimit * 1.05 : Double.infinity

        let byDay = Dictionary(grouping: food) { cal.startOfDay(for: $0.date) }
        var cursor  = start
        var current = 0
        var best    = 0
        while cursor <= today {
            if let entries = byDay[cursor],
               entries.reduce(0.0, { $0 + $1.kcal }) <= limit {
                current += 1
                best = max(best, current)
            } else {
                current = 0
            }
            cursor = cal.date(byAdding: .day, value: 1, to: cursor)!
        }
        return best
    }

    private var streakColor: Color {
        if maxStreak >= 7 { return Color("MilestoneColor") }
        if maxStreak >= 3 { return Color("IntakeColor") }
        return Color("TrendOrangeColor")
    }

    private var feedbackText: String {
        if maxStreak >= 7 { return FitCycleLocalization.string("已经形成一周节奏，很值得保留") }
        if maxStreak >= 3 { return FitCycleLocalization.string("连续达标开始成型，冲一周") }
        return FitCycleLocalization.string("从连续 3 天开始建立手感")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "flame.fill").foregroundStyle(streakColor)
                Text(FitCycleLocalization.string("本月最长连续达标"))
                    .fitCycleCardTitle()
            }

            Group {
                if maxStreak > 0 {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text("\(maxStreak)")
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .foregroundStyle(streakColor)
                            Text(FitCycleLocalization.string("天"))
                                .font(.title3.weight(.medium))
                                .foregroundStyle(streakColor.opacity(0.8))
                            Spacer()
                        }
                        Text(feedbackText).font(.caption).foregroundStyle(streakColor)
                    }
                } else {
                    HStack(spacing: 8) {
                        Image(systemName: "flame").foregroundStyle(Color("MilestoneColor").opacity(0.4))
                        Text(FitCycleLocalization.string("暂无达标记录")).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}

// MARK: - 2.4b 本月运动频率

private struct MonthExerciseFrequencyCard: View {
    let exercises: [ExerciseEntry]

    private var elapsedDays: Int {
        let cal = Calendar.current
        let start = cal.date(from: cal.dateComponents([.year, .month], from: Date()))!
        return max(1, (cal.dateComponents([.day], from: start, to: Date()).day ?? 0) + 1)
    }

    private var activeDays: Int {
        Set(exercises.map { Calendar.current.startOfDay(for: $0.date) }).count
    }

    private var weeklyFrequency: Double {
        Double(activeDays) / Double(elapsedDays) * 7.0
    }

    private var frequencyColor: Color {
        if weeklyFrequency >= 3 { return Color("TrendBlueColor") }
        if weeklyFrequency >= 1.5 { return Color("TrendOrangeColor") }
        return Color("TrendRedColor")
    }

    private var feedbackText: String {
        if weeklyFrequency >= 3 { return FitCycleLocalization.string("运动频率很稳，恢复也要跟上") }
        if weeklyFrequency >= 1.5 { return FitCycleLocalization.string("频率正在建立，争取每周 3 天") }
        return FitCycleLocalization.string("运动偏少，先安排一次低门槛活动")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "calendar.badge.clock").foregroundStyle(frequencyColor)
                Text(FitCycleLocalization.string("本月运动频率"))
                    .fitCycleCardTitle()
            }

            Group {
                if activeDays > 0 {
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
                        Text(feedbackText + String(format: FitCycleLocalization.string(" · 已运动 %lld 天"), activeDays))
                            .font(.caption)
                            .foregroundStyle(frequencyColor)
                    }
                } else {
                    Text(FitCycleLocalization.string("本月还没有运动记录"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}

// MARK: - 2.5 本月运动总览

private struct MonthExerciseCard: View {
    let exercises: [ExerciseEntry]

    private var totalMinutes: Int {
        Int(exercises.reduce(0.0) { $0 + $1.durationMinutes })
    }

    private var totalKcal: Double {
        exercises.reduce(0.0) { $0 + $1.kcal }
    }

    private var activeDays: Int {
        Set(exercises.map { Calendar.current.startOfDay(for: $0.date) }).count
    }

    private var exerciseColor: Color {
        if activeDays >= 12 { return Color("TrendBlueColor") }
        if activeDays >= 6 { return Color("IntakeColor") }
        return Color("TrendOrangeColor")
    }

    private var feedbackText: String {
        if activeDays >= 12 { return FitCycleLocalization.string("本月运动很规律，注意安排休息日") }
        if activeDays >= 6 { return FitCycleLocalization.string("运动习惯正在稳定形成") }
        return FitCycleLocalization.string("记录到运动就很好，继续增加频率")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "figure.run").foregroundStyle(exerciseColor)
                Text(FitCycleLocalization.string("本月运动总览"))
                    .fitCycleCardTitle()
            }

            Group {
                if exercises.isEmpty {
                    HStack(spacing: 8) {
                        Image(systemName: "figure.run").foregroundStyle(Color("BurnColor").opacity(0.4))
                        Text(FitCycleLocalization.string("本月暂无运动记录")).font(.subheadline).foregroundStyle(.secondary)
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
                        Text(feedbackText + String(format: FitCycleLocalization.string(" · 共 %lld 天"), activeDays)).font(.caption).foregroundStyle(exerciseColor)
                    }
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}

// MARK: - 2.6 本月最低体重

private struct MonthLowestWeightCard: View {
    let weights: [WeightEntry]

    private var lowest: WeightEntry? {
        weights.min(by: { $0.weightKg < $1.weightKg })
    }

    private var firstWeight: Double? {
        weights.first?.weightKg
    }

    private var dateLabel: String {
        guard let date = lowest?.date else { return "" }
        return FitCycleLocalization.formattedMonthDay(date)
    }

    private var feedbackText: String {
        guard let lowest, let firstWeight else { return "" }
        let loss = firstWeight - lowest.weightKg
        if loss >= 1.0 { return String(format: FitCycleLocalization.string("比月初低 %.1f kg，阶段成果明确"), loss) }
        if loss > 0.05 { return String(format: FitCycleLocalization.string("比月初低 %.1f kg，趋势正在出现"), loss) }
        return FitCycleLocalization.string("先积累更多体重记录，观察真实低点")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "arrow.down.circle.fill").foregroundStyle(Color("WeightColor"))
                Text(FitCycleLocalization.string("本月最低体重"))
                    .fitCycleCardTitle()
            }

            Group {
                if let lowest {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text(String(format: "%.1f", lowest.weightKg))
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .foregroundStyle(Color("WeightColor"))
                            Text("kg")
                                .font(.title3.weight(.medium))
                                .foregroundStyle(Color("WeightColor").opacity(0.8))
                            Spacer()
                        }
                        Text(String(format: FitCycleLocalization.string("%@ 记录 · %@"), dateLabel, feedbackText))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Text(FitCycleLocalization.string("记录体重后查看本月阶段低点"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}
