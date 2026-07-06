import SwiftUI
import SwiftData

struct CurrentPlanView: View {
    @Query private var profiles: [UserProfile]
    @Query(sort: \Plan.createdAt, order: .reverse) private var plans: [Plan]
    @Query(sort: \WeightEntry.date, order: .reverse) private var weights: [WeightEntry]
    @Query(sort: \FoodEntry.date) private var allFood: [FoodEntry]
    @Query(sort: \ExerciseEntry.date) private var allExercise: [ExerciseEntry]

    @State private var showAbandonAlert = false
    @State private var showCompleteAlert = false
    @State private var showSummaryReport = false

    private let engine = CalculationEngine()

    private var profile: UserProfile? { profiles.first }
    private var activePlan: Plan? { plans.first { $0.status == .active } }
    private var completedPlan: Plan? { plans.first { $0.status == .completed } }
    private var displayPlan: Plan? { activePlan ?? completedPlan }
    private var latestWeight: WeightEntry? { weights.first }
    private var unit: WeightDisplayUnit { profile?.preferredWeightUnit ?? .kilogram }

    private var progress: Double {
        guard let plan = displayPlan, let latestWeight else { return 0 }
        return engine.calculateProgress(
            startWeightKg: plan.startWeightKg,
            currentWeightKg: latestWeight.weightKg,
            targetWeightKg: plan.targetWeightKg
        )
    }

    private var weightDelta: Double? {
        guard let plan = displayPlan, let latestWeight else { return nil }
        return latestWeight.weightKg - plan.startWeightKg
    }

    var body: some View {
        ScrollView {
            VStack(spacing: FitCycleLayout.cardVerticalSpacing) {
                if let plan = displayPlan {
                    heroCard(plan)
                    metricGrid(plan)
                    detailsCard(plan)
                    habitsCard(plan)
                    actionCard(plan)
                } else {
                    emptyCard
                }
            }
            .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
            .padding(.vertical, FitCycleLayout.pageVerticalPadding)
        }
        .scrollIndicators(.hidden)
        .background(Color(.systemGroupedBackground))
        .navigationTitle(FitCycleLocalization.string("当前周期"))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showSummaryReport) {
            if let plan = completedPlan ?? activePlan {
                PlanSummaryReportView(
                    plan: plan,
                    allFood: allFood,
                    allExercise: allExercise,
                    allWeights: weights
                )
            }
        }
        .alert(FitCycleLocalization.string("确认结束周期？"), isPresented: $showAbandonAlert) {
            Button(FitCycleLocalization.string("放弃"), role: .destructive) { activePlan?.status = .abandoned }
            Button(FitCycleLocalization.string("取消"), role: .cancel) {}
        } message: {
            Text(FitCycleLocalization.string("该操作不可恢复，周期数据将保留供复盘。"))
        }
        .alert(FitCycleLocalization.string("标记为已完成？"), isPresented: $showCompleteAlert) {
            Button(FitCycleLocalization.string("确认完成")) { activePlan?.status = .completed }
            Button(FitCycleLocalization.string("取消"), role: .cancel) {}
        } message: {
            Text(FitCycleLocalization.string("周期数据将保留，可在「趋势」Tab查看总结报告。"))
        }
    }

    private func heroCard(_ plan: Plan) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(plan.status == .active ? FitCycleLocalization.string("进行中的减脂周期") : FitCycleLocalization.string("最近完成周期"))
                        .font(.title2.weight(.bold))
                    Text(String(format: FitCycleLocalization.string("%@ · %@ 开始"),
                                plan.duration.profileLabel,
                                FitCycleLocalization.formattedMonthDay(plan.startDate, includeYear: true)))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: plan.status == .active ? "calendar.badge.clock" : "checkmark.seal.fill")
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(plan.status == .active ? Color("IntakeColor") : Color("MilestoneColor"))
            }

            HStack(alignment: .lastTextBaseline, spacing: 6) {
                FitCycleMetricValue(
                    value: String(format: "%.0f%%", progress),
                    unit: "",
                    tint: Color("IntakeColor")
                )
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                    Text(FitCycleLocalization.string("目标"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    FitCycleMetricValue(
                        value: unit.formatted(kg: plan.targetWeightKg),
                        unit: "",
                        tint: Color("WeightColor"),
                        valueSize: 28
                    )
                }
            }

            FitCycleProgressBar(value: progress / 100, tint: Color("IntakeColor"))
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

    private func metricGrid(_ plan: Plan) -> some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: FitCycleLayout.metricGridSpacing), count: 2),
            spacing: FitCycleLayout.metricGridSpacing
        ) {
            metric(FitCycleLocalization.string("已进行"), value: "\(daysPassed(plan))", unit: FitCycleLocalization.string("天"), color: Color.accentColor)
            metric(FitCycleLocalization.string("剩余"), value: "\(daysRemaining(plan))", unit: FitCycleLocalization.string("天"), color: Color("IntakeColor"))
            metric(FitCycleLocalization.string("起始"), value: unit.formatted(kg: plan.startWeightKg), unit: "", color: Color("WeightColor"))
            metric(FitCycleLocalization.string("变化"), value: weightDeltaText, unit: "", color: weightDeltaColor)
        }
    }

    private func metric(_ title: String, value: String, unit: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack(alignment: .lastTextBaseline, spacing: 3) {
                FitCycleMetricValue(
                    value: value,
                    unit: unit,
                    tint: color,
                    valueSize: value.count > 7 ? 24 : 30
                )
            }
        }
        .padding(FitCycleLayout.compactCardPadding)
        .frame(maxWidth: .infinity, minHeight: 104, alignment: .leading)
        .fitCycleCard()
    }

    private func detailsCard(_ plan: Plan) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(FitCycleLocalization.string("周期信息"), systemImage: "list.bullet.rectangle.fill")
                .font(.headline)
                .foregroundStyle(Color("IntakeColor"))
            VStack(spacing: 12) {
                detailRow(FitCycleLocalization.string("周期长度"), value: plan.duration.profileLabel)
                detailRow(FitCycleLocalization.string("开始日期"), value: FitCycleLocalization.formattedMonthDay(plan.startDate, includeYear: true))
                detailRow(FitCycleLocalization.string("计划结束"), value: FitCycleLocalization.formattedMonthDay(endDate(plan), includeYear: true))
                detailRow(FitCycleLocalization.string("当前状态"), value: plan.status.profileTitle)
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

    private func habitsCard(_ plan: Plan) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(FitCycleLocalization.string("周期设置"), systemImage: "slider.horizontal.3")
                .font(.headline)
                .foregroundStyle(Color.accentColor)
            VStack(spacing: 12) {
                detailRow(FitCycleLocalization.string("放纵日"), value: plan.cheatDayEnabled ? weekdayText(plan.cheatDayWeekday) : FitCycleLocalization.string("未开启"))
                detailRow(FitCycleLocalization.string("轻断食"), value: plan.intermittentFastingMode.profileTitle)
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

    @ViewBuilder
    private func actionCard(_ plan: Plan) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(FitCycleLocalization.string("操作"), systemImage: "ellipsis.circle.fill")
                .font(.headline)
                .foregroundStyle(Color("MilestoneColor"))

            if plan.status == .active {
                NavigationLink {
                    EditPlanView(plan: plan, profile: profile)
                } label: {
                    actionRow(FitCycleLocalization.string("修改周期"), icon: "pencil.circle.fill", tint: Color.accentColor)
                }
                .fitCyclePressableCard()

                Button { showCompleteAlert = true } label: {
                    actionRow(FitCycleLocalization.string("标记周期已完成"), icon: "checkmark.circle.fill", tint: Color("IntakeColor"))
                }
                .fitCyclePressableCard()

                Button(role: .destructive) { showAbandonAlert = true } label: {
                    actionRow(FitCycleLocalization.string("结束 / 放弃周期"), icon: "xmark.circle.fill", tint: Color("BurnColor"))
                }
                .fitCyclePressableCard()
            } else {
                Button { showSummaryReport = true } label: {
                    actionRow(FitCycleLocalization.string("查看周期总结"), icon: "doc.text.magnifyingglass", tint: Color("MilestoneColor"))
                }
                .fitCyclePressableCard()
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

    private var emptyCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Image(systemName: "calendar.badge.plus")
                .font(.system(size: 38, weight: .semibold))
                .foregroundStyle(Color("IntakeColor"))
            Text(FitCycleLocalization.string("暂无进行中的周期"))
                .font(.title2.weight(.bold))
            Text(FitCycleLocalization.string("完成首次设置后，当前周期、目标体重和进度会显示在这里。"))
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

    private func actionRow(_ title: String, icon: String, tint: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(tint)
                .frame(width: 28)
            Text(title)
                .font(.body.weight(.medium))
                .foregroundStyle(.primary)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    private func detailRow(_ title: String, value: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.body.weight(.semibold).monospacedDigit())
                .foregroundStyle(.primary)
        }
    }

    private func daysPassed(_ plan: Plan) -> Int {
        max(0, Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: plan.startDate), to: Calendar.current.startOfDay(for: Date())).day ?? 0) + 1
    }

    private func daysRemaining(_ plan: Plan) -> Int {
        max(0, plan.duration.days - daysPassed(plan))
    }

    private func endDate(_ plan: Plan) -> Date {
        Calendar.current.date(byAdding: .day, value: plan.duration.days - 1, to: plan.startDate) ?? plan.startDate
    }

    private var weightDeltaText: String {
        guard let weightDelta else { return "—" }
        let sign = weightDelta > 0 ? "+" : ""
        return "\(sign)\(String(format: "%.1f", weightDelta)) kg"
    }

    private var weightDeltaColor: Color {
        guard let weightDelta else { return .secondary }
        return weightDelta <= 0 ? Color("WeightColor") : Color("BurnColor")
    }

    private func weekdayText(_ weekday: Int?) -> String {
        guard let weekday else { return FitCycleLocalization.string("已开启") }
        let names = [
            FitCycleLocalization.string("周日"),
            FitCycleLocalization.string("周一"),
            FitCycleLocalization.string("周二"),
            FitCycleLocalization.string("周三"),
            FitCycleLocalization.string("周四"),
            FitCycleLocalization.string("周五"),
            FitCycleLocalization.string("周六")
        ]
        guard names.indices.contains(weekday - 1) else { return FitCycleLocalization.string("已开启") }
        return names[weekday - 1]
    }
}

private extension PlanStatus {
    var profileTitle: String {
        switch self {
        case .active: return FitCycleLocalization.string("进行中")
        case .completed: return FitCycleLocalization.string("已完成")
        case .abandoned: return FitCycleLocalization.string("已放弃")
        }
    }
}

private extension IFMode? {
    var profileTitle: String {
        guard let mode = self, mode != IFMode.none else {
            return FitCycleLocalization.string("未开启")
        }

        switch mode {
        case .sixteenEight: return "16+8"
        case .twentyFour: return "20+4"
        case .none: return FitCycleLocalization.string("未开启")
        }
    }
}
