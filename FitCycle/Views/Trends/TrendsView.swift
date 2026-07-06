import SwiftUI
import SwiftData

// MARK: - Tabs

enum TrendsTab: String, CaseIterable {
    case month   = "月"
    case cycle   = "周期"
    case overall = "整体"

    var displayName: String {
        FitCycleLocalization.string(rawValue)
    }
}

// TimeRange still referenced by IntakeBurnChartView and ExerciseChartView (kept to avoid compile errors)
enum TimeRange: String, CaseIterable {
    case week  = "周"
    case month = "月"
    case plan  = "周期"

    func startDate(relativeTo plan: Plan?) -> Date {
        let cal = Calendar.current
        let today = Date()
        switch self {
        case .week:
            return cal.date(byAdding: .day, value: -6, to: cal.startOfDay(for: today))!
        case .month:
            return cal.date(byAdding: .day, value: -29, to: cal.startOfDay(for: today))!
        case .plan:
            return plan?.startDate ?? cal.date(byAdding: .day, value: -29, to: cal.startOfDay(for: today))!
        }
    }

    func endDate(relativeTo plan: Plan?) -> Date {
        let cal = Calendar.current
        let today = Date()
        if self == .plan, let p = plan {
            let planEnd = cal.date(byAdding: .day, value: p.duration.days - 1, to: p.startDate)!
            return min(today, planEnd)
        }
        return today
    }
}

// MARK: - Root View

struct TrendsView: View {
    @Query(sort: \FoodEntry.date)     private var allFood:     [FoodEntry]
    @Query(sort: \ExerciseEntry.date) private var allExercise: [ExerciseEntry]
    @Query(sort: \WeightEntry.date)   private var allWeights:  [WeightEntry]
    @Query(sort: \WaterEntry.date)    private var allWater:    [WaterEntry]
    @Query private var profiles: [UserProfile]
    @Query(sort: \Plan.createdAt, order: .reverse) private var plans: [Plan]

    @Environment(HealthDataSnapshot.self) private var healthSnapshot
    @State private var selectedTab: TrendsTab = .month
    @State private var showReport  = false
    @State private var showHealthInsights = false
    @State private var toolbarHapticTrigger = 0
    private let engine = CalculationEngine()

    private var profile:       UserProfile? { profiles.first }
    private var activePlan:    Plan? { plans.first { $0.status == .active } }
    private var completedPlan: Plan? { plans.first { $0.status == .completed } }
    private var currentPlan:   Plan? { activePlan ?? completedPlan }
    private var hasNoTrendData: Bool {
        allFood.isEmpty && allExercise.isEmpty && allWeights.isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: FitCycleLayout.cardVerticalSpacing) {
                    Picker("", selection: $selectedTab) {
                        ForEach(TrendsTab.allCases, id: \.self) { Text($0.displayName).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    if hasNoTrendData {
                        TrendsEmptyInsightCard(selectedTab: selectedTab)
                    } else {
                        switch selectedTab {
                        case .month:
                            TrendsMonthView(
                                plan:             currentPlan,
                                profile:          profile,
                                allFood:          allFood,
                                allWeights:       allWeights,
                                allExercise:      allExercise,
                                recentDailyBurns: healthSnapshot.recentDailyBurns,
                                computedTDEE:     computedTDEE,
                                intakeLimit:      intakeLimit
                            )

                        case .cycle:
                            if completedPlan != nil {
                                Button { showReport = true } label: {
                                    SummaryEntryCard()
                                }
                                .fitCyclePressableCard()
                            }
                            TrendsCycleView(
                                plan:             currentPlan,
                                allFood:          allFood,
                                allExercise:      allExercise,
                                allWeights:       allWeights,
                                recentDailyBurns: healthSnapshot.recentDailyBurns,
                                computedTDEE:     computedTDEE,
                                profile:          profile
                            )

                        case .overall:
                            TrendsOverallView(
                                plans:       plans,
                                profile:     profile,
                                allWeights:  allWeights,
                                allExercise: allExercise,
                                allFood:     allFood,
                                computedTDEE: computedTDEE
                            )
                        }
                    }
                }
                .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
                .padding(.vertical, FitCycleLayout.pageVerticalPadding)
            }
            .scrollIndicators(.hidden)
            .background(Color(.systemGroupedBackground))
            .task { await healthSnapshot.refresh() }
            .navigationTitle(FitCycleLocalization.string("趋势"))
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        toolbarHapticTrigger += 1
                        showHealthInsights = true
                    } label: {
                        Image(systemName: "info.circle")
                            .font(.body.weight(.semibold))
                    }
                    .accessibilityLabel("today.insights.button")
                }
            }
            .sensoryFeedback(.impact(weight: .light), trigger: toolbarHapticTrigger)
        }
        .sheet(isPresented: $showReport) {
            if let plan = completedPlan {
                PlanSummaryReportView(
                    plan: plan,
                    allFood: allFood,
                    allExercise: allExercise,
                    allWeights: allWeights
                )
            }
        }
        .sheet(isPresented: $showHealthInsights) {
            TodayHealthInsightSheet(insight: healthInsight)
                .presentationDetents([.fraction(0.72), .large])
                .presentationCornerRadius(FitCycleLayout.cardRadius)
        }
    }

    // MARK: - Calculations

    // Stable full-day TDEE estimate for chart fallback
    private var computedTDEE: Double {
        guard let p = profile else { return 2000 }
        let age = Calendar.current.dateComponents([.year], from: p.birthDate, to: Date()).year ?? 30
        let weightKg = allWeights.last?.weightKg ?? currentPlan?.startWeightKg ?? 65.0
        let bmr = engine.calculateBMR(weightKg: weightKg, heightCm: p.heightCm, age: age, gender: p.gender)
        return bmr * p.activityLevel.coefficient
    }

    // Daily intake limit used for 月-view goal-hit calculation
    private var intakeLimit: Double {
        guard let p = activePlan, let prof = profile else { return computedTDEE }
        let weightLoss = max(0, p.startWeightKg - p.targetWeightKg)
        let budget = engine.calculateDailyBudget(
            tdee: computedTDEE,
            targetWeightLossKg: weightLoss,
            durationDays: p.duration.days
        )
        let minIntake: Double = prof.gender == .female ? 1200 : 1500
        return max(budget.intakeLimit, minIntake)
    }

    private var todayFood: [FoodEntry] {
        allFood.filter { Calendar.current.isDateInToday($0.date) }
    }

    private var todayExercise: [ExerciseEntry] {
        allExercise.filter { Calendar.current.isDateInToday($0.date) }
    }

    private var todayWaterMl: Double {
        allWater
            .filter { Calendar.current.isDateInToday($0.date) }
            .reduce(0) { $0 + $1.milliliters }
    }

    private var currentWeightKg: Double {
        allWeights.last?.weightKg ?? currentPlan?.startWeightKg ?? 65.0
    }

    private var sevenDayWeightDeltaKg: Double? {
        let sorted = allWeights.sorted { $0.date < $1.date }
        guard let latest = sorted.last else { return nil }
        let cutoff = Calendar.current.date(byAdding: .day, value: -7, to: latest.date) ?? latest.date
        let baseline = sorted.last { $0.date <= cutoff } ?? sorted.first
        guard let baseline, baseline.id != latest.id else { return nil }
        return latest.weightKg - baseline.weightKg
    }

    private var currentPlanProgress: Double? {
        guard let plan = currentPlan else { return nil }
        let cal = Calendar.current
        let start = cal.startOfDay(for: plan.startDate)
        let today = cal.startOfDay(for: Date())
        let passed = max(0, cal.dateComponents([.day], from: start, to: today).day ?? 0)
        let currentDay = min(plan.duration.days, passed + 1)
        return Double(currentDay) / Double(max(1, plan.duration.days))
    }

    private var todayBurnKcal: Double {
        todayBurnDisplayValue.kcal
    }

    private var todayBurnDisplayValue: BurnDisplayValue {
        guard let p = profile else { return BurnDisplayValue(kcal: computedTDEE, quality: .estimated) }
        return healthSnapshot.displayBurnValue(for: Date(), profile: p, currentWeightKg: currentWeightKg)
    }

    private var recommendedWaterMl: Double {
        guard let p = profile else { return 2000 }
        let base = currentWeightKg * 35
        let activityBonus: Double
        switch p.activityLevel {
        case .sedentary: activityBonus = 0
        case .light:     activityBonus = 200
        case .moderate:  activityBonus = 400
        case .active:    activityBonus = 600
        }
        return min(max(base + activityBonus, 1500), 4000)
    }

    private var healthInsight: TodayHealthInsight {
        TodayHealthInsight(
            intakeKcal: todayFood.reduce(0) { $0 + $1.kcal },
            burnKcal: todayBurnKcal,
            burnDataQuality: todayBurnDisplayValue.quality,
            exerciseMinutes: todayExercise.reduce(0) { $0 + $1.durationMinutes },
            waterMl: todayWaterMl,
            recommendedWaterMl: recommendedWaterMl,
            sleep: healthSnapshot.lastNightSleep,
            currentWeightKg: allWeights.last?.weightKg,
            sevenDayWeightDeltaKg: sevenDayWeightDeltaKg,
            planProgress: currentPlanProgress
        )
    }
}

private struct TrendsEmptyInsightCard: View {
    let selectedTab: TrendsTab

    private var message: String {
        switch selectedTab {
        case .month:
            return "trends.empty.month.message"
        case .cycle:
            return "trends.empty.cycle.message"
        case .overall:
            return "trends.empty.overall.message"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            FitCycleInsightEmptyState(
                systemImage: "chart.xyaxis.line",
                title: "trends.empty.title",
                message: message,
                tint: Color("TrendBlueColor")
            )

            Divider()

            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "scalemass.fill")
                    .foregroundStyle(Color("WeightColor"))
                Text("trends.empty.weightNote")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "waveform.path.ecg.rectangle.fill")
                    .foregroundStyle(Color("TrendBlueColor"))
                Text("trends.notice.dataTrust.message.short")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .fitCycleCard()
    }
}

// MARK: - Summary Entry Card

private struct SummaryEntryCard: View {
    var body: some View {
        HStack {
            Image(systemName: "doc.text.fill")
                .font(.title3)
                .foregroundStyle(Color("MilestoneColor"))
            Text(FitCycleLocalization.string("查看周期总结报告"))
                .font(.subheadline.weight(.medium))
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(FitCycleLayout.compactCardPadding)
        .fitCycleCard()
    }
}

// MARK: - Shared BMI Card

struct TrendBMICard: View {
    let title: String
    let weights: [WeightEntry]
    let profile: UserProfile?
    let targetWeightKg: Double?
    let emptyText: String

    private var sortedWeights: [WeightEntry] {
        weights.sorted { $0.date < $1.date }
    }

    private var heightMeters: Double? {
        guard let heightCm = profile?.heightCm, heightCm > 0 else { return nil }
        return heightCm / 100.0
    }

    private var currentBMI: Double? {
        guard let heightMeters, let weight = sortedWeights.last?.weightKg else { return nil }
        return weight / (heightMeters * heightMeters)
    }

    private var startBMI: Double? {
        guard let heightMeters, let weight = sortedWeights.first?.weightKg else { return nil }
        return weight / (heightMeters * heightMeters)
    }

    private var targetBMI: Double? {
        guard let heightMeters, let targetWeightKg else { return nil }
        return targetWeightKg / (heightMeters * heightMeters)
    }

    private var bmiDelta: Double? {
        guard let currentBMI, let startBMI, sortedWeights.count >= 2 else { return nil }
        return currentBMI - startBMI
    }

    private var statusColor: Color {
        guard let currentBMI else { return Color("BMIColor") }
        if currentBMI < 18.5 { return Color("BurnColor") }
        if currentBMI < 24.0 { return Color("IntakeColor") }
        if currentBMI < 28.0 { return Color("TrendOrangeColor") }
        return Color("BurnColor")
    }

    private var statusText: String {
        guard let currentBMI else { return "" }
        if currentBMI < 18.5 { return FitCycleLocalization.string("低于健康下限，建议避免继续减重") }
        if currentBMI < 24.0 { return FitCycleLocalization.string("处于健康区间，关注体脂和围度变化") }
        if currentBMI < 28.0 { return FitCycleLocalization.string("略高于健康区间，保持温和缺口") }
        return FitCycleLocalization.string("高于健康区间，优先稳住记录和节奏")
    }

    private var detailText: String {
        if let targetBMI {
            return String(format: FitCycleLocalization.string("目标 BMI %.1f · 健康区间 18.5–23.9"), targetBMI)
        }
        if let delta = bmiDelta {
            let sign = delta < 0 ? "" : "+"
            return String(format: FitCycleLocalization.string("本段变化 %@%.1f · 健康区间 18.5–23.9"), sign, delta)
        }
        return FitCycleLocalization.string("健康区间 18.5–23.9")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "person.text.rectangle.fill")
                    .foregroundStyle(Color("BMIColor"))
                Text(FitCycleLocalization.string(title))
                    .fitCycleCardTitle()
            }

            Group {
                if profile == nil {
                    FitCycleInsightEmptyState(
                        systemImage: "ruler",
                        title: "trends.bmi.empty.height.title",
                        message: "trends.bmi.empty.height.message",
                        tint: Color("BMIColor")
                    )
                } else if let currentBMI {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text(String(format: "%.1f", currentBMI))
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .foregroundStyle(statusColor)
                                .monospacedDigit()
                            Text("BMI")
                                .font(.title3.weight(.medium))
                                .foregroundStyle(statusColor.opacity(0.8))
                            Spacer()
                        }

                        Text(detailText)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        Text(statusText)
                            .font(.caption)
                            .foregroundStyle(statusColor)
                            .lineLimit(1)
                    }
                } else {
                    FitCycleInsightEmptyState(
                        systemImage: "scalemass.fill",
                        title: "trends.bmi.empty.weight.title",
                        message: emptyText,
                        tint: Color("BMIColor")
                    )
                }
            }
            .fitCycleTrendCardContent()
        }
        .fitCycleTrendCard()
    }
}
