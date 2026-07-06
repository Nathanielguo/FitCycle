import SwiftUI
import SwiftData

// MARK: - Root

struct TodayView: View {
    var switchToProfile: () -> Void = {}

    @Query private var profiles: [UserProfile]
    @Query private var plans: [Plan]
    @Query(sort: \WeightEntry.date, order: .reverse) private var weights: [WeightEntry]
    @State private var showDateReview = false
    @State private var dateReviewFeedback = 0

    private var profile: UserProfile? { profiles.first }
    private var activePlan: Plan? { plans.first { $0.status == .active } }

    var body: some View {
        NavigationStack {
            TodayBodyView(
                profile: profile,
                plan: activePlan,
                recentWeights: Array(weights.prefix(7)),
                greeting: greeting,
                switchToProfile: switchToProfile
            )
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Text(dateLabel)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 8)
                        .padding(.leading, 8)
                        .contentShape(Rectangle())
                        .accessibilityHint(FitCycleLocalization.string("today.dateReview.tapHint"))
                        .onTapGesture {
                            dateReviewFeedback += 1
                            withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
                                showDateReview = true
                            }
                        }
                }
            }
            .sensoryFeedback(.selection, trigger: dateReviewFeedback)
            .sheet(isPresented: $showDateReview) {
                TodayDateReviewSheet(
                    initialDate: Date(),
                    profile: profile,
                    plan: activePlan
                )
                .presentationCornerRadius(FitCycleLayout.emphasizedCardRadius)
            }
        }
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let base: String
        switch hour {
        case 5..<12:  base = FitCycleLocalization.string("today.greeting.morning")
        case 12..<18: base = FitCycleLocalization.string("today.greeting.afternoon")
        case 18..<24: base = FitCycleLocalization.string("today.greeting.evening")
        default:      base = FitCycleLocalization.string("today.greeting.lateNight")
        }
        let name = (profile?.nickname ?? "").trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return base }
        return String(format: FitCycleLocalization.string("today.greeting.name.format"), base, name)
    }

    private var dateLabel: String {
        Date().formatted(.dateTime.month(.abbreviated).day().weekday(.abbreviated).locale(FitCycleLocalization.preferredLocale))
    }
}

// MARK: - Body (owns today-filtered @Query)

private struct TodayBodyView: View {
    let profile: UserProfile?
    let plan: Plan?
    let recentWeights: [WeightEntry]
    let greeting: String
    let switchToProfile: () -> Void

    @Query private var todayFood: [FoodEntry]
    @Query private var todayExercise: [ExerciseEntry]
    @Query private var todayWater: [WaterEntry]
    @Environment(HealthDataSnapshot.self) private var healthSnapshot
    @Environment(\.modelContext) private var modelContext

    @State private var showFoodPicker = false
    @State private var showExercisePicker = false
    @State private var showWeightEntry = false
    @State private var showWaterEntry = false

    private let engine = CalculationEngine()

    init(profile: UserProfile?, plan: Plan?, recentWeights: [WeightEntry], greeting: String, switchToProfile: @escaping () -> Void = {}) {
        self.profile = profile
        self.plan = plan
        self.recentWeights = recentWeights
        self.greeting = greeting
        self.switchToProfile = switchToProfile
        let cal = Calendar.current
        let start = cal.startOfDay(for: Date())
        let end   = cal.date(byAdding: .day, value: 1, to: start)!
        _todayFood = Query(
            filter: #Predicate<FoodEntry> { $0.date >= start && $0.date < end },
            sort: \FoodEntry.date
        )
        _todayExercise = Query(
            filter: #Predicate<ExerciseEntry> { $0.date >= start && $0.date < end },
            sort: \ExerciseEntry.date
        )
        _todayWater = Query(
            filter: #Predicate<WaterEntry> { $0.date >= start && $0.date < end },
            sort: \WaterEntry.date
        )
    }

    // MARK: Computed

    private var totalIntakeKcal: Double { todayFood.reduce(0) { $0 + $1.kcal } }
    private var totalWaterMl: Double { todayWater.reduce(0) { $0 + $1.milliliters } }

    // Real-time burn: matches Log's HealthKit active+resting display.
    private var totalBurnKcal: Double {
        burnDisplayValue.kcal
    }

    private var burnDisplayValue: BurnDisplayValue {
        guard let p = profile else { return BurnDisplayValue(kcal: 2000, quality: .estimated) }
        let wt = recentWeights.first?.weightKg ?? plan?.startWeightKg ?? 65.0
        return healthSnapshot.displayBurnValue(for: Date(), profile: p, currentWeightKg: wt)
    }

    private var intakeLimit: Double {
        totalBurnKcal
    }

    private var currentWeightKg: Double {
        recentWeights.first?.weightKg ?? plan?.startWeightKg ?? 65.0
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

    private func isPlanExpired(_ p: Plan) -> Bool {
        let cal = Calendar.current
        let endDate = cal.date(byAdding: .day, value: p.duration.days, to: p.startDate)!
        return cal.startOfDay(for: Date()) > cal.startOfDay(for: endDate)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: FitCycleLayout.cardVerticalSpacing) {
                TodayGreetingHeader(greeting: greeting)

                if let p = plan, isPlanExpired(p) {
                    PlanExpiryBannerView(onTap: switchToProfile)
                        .todayCardEntrance(index: 1)
                }

                CalorieRingCard(
                    intakeKcal: totalIntakeKcal,
                    intakeLimit: intakeLimit,
                    burnDataQuality: burnDisplayValue.quality
                )
                .todayCardEntrance(index: 2)

                CalorieDeficitEquivalentCard(
                    intakeKcal: totalIntakeKcal,
                    burnKcal: totalBurnKcal
                )
                .todayCardEntrance(index: 3)

                WaterProgressCard(
                    waterMl: totalWaterMl,
                    recommendedMl: recommendedWaterMl
                )
                .todayCardEntrance(index: 4)

                if let p = plan {
                    PlanProgressCard(
                        plan: p,
                        currentWeightKg: recentWeights.first?.weightKg,
                        weightUnit: profile?.preferredWeightUnit ?? .kilogram,
                        engine: engine
                    )
                    .todayCardEntrance(index: 5)
                }

                WeightTrendCard(
                    weights: recentWeights,
                    plan: plan,
                    weightUnit: profile?.preferredWeightUnit ?? .kilogram,
                    engine: engine
                )
                .todayCardEntrance(index: 6)

                if let sleep = healthSnapshot.lastNightSleep {
                    SleepCard(sleep: sleep)
                        .todayCardEntrance(index: 7)
                }

                QuickLogButton(
                    onFoodTap:    { showFoodPicker = true },
                    onExerciseTap:{ showExercisePicker = true },
                    onWeightTap:  { showWeightEntry = true },
                    onWaterTap:   { showWaterEntry = true }
                )
                .todayCardEntrance(index: 8)
            }
            .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
            .padding(.vertical, 12)
        }
        .scrollIndicators(.hidden)
        .background(Color(.systemGroupedBackground))
        .task {
            // Refresh once on appear, then keep HealthKit values reasonably current.
            // Task is automatically cancelled when the view disappears.
            while !Task.isCancelled {
                await healthSnapshot.refresh()
                WidgetSnapshotPublisher.publish(context: modelContext, healthSnapshot: healthSnapshot)
                try? await Task.sleep(for: HealthDataSnapshot.liveRefreshIntervalSeconds)
            }
        }
        .sheet(isPresented: $showFoodPicker) {
            FoodPickerView(mealType: currentMealType, date: Date())
                .presentationCornerRadius(FitCycleLayout.cardRadius)
        }
        .sheet(isPresented: $showExercisePicker) {
            ExercisePickerView(date: Date())
                .presentationCornerRadius(FitCycleLayout.cardRadius)
        }
        .sheet(isPresented: $showWeightEntry) {
            if let p = profile {
                NavigationStack {
                    RecordWeightView(
                        date: Date(),
                        profile: p,
                        initialWeightKg: recentWeights.first?.weightKg
                    )
                }
                    .presentationCornerRadius(FitCycleLayout.cardRadius)
            }
        }
        .sheet(isPresented: $showWaterEntry) {
            NavigationStack {
                RecordWaterView(date: Date())
            }
            .presentationCornerRadius(FitCycleLayout.cardRadius)
        }
    }

    private var currentMealType: MealType {
        let h = Calendar.current.component(.hour, from: Date())
        switch h {
        case 6..<10:  return .breakfast
        case 11..<14: return .lunch
        case 17..<21: return .dinner
        default:      return .snack
        }
    }

}

private extension View {
    func todayCardEntrance(index: Int) -> some View {
        modifier(TodayCardEntranceModifier(index: index))
    }
}

private struct TodayCardEntranceModifier: ViewModifier {
    let index: Int
    @State private var appeared = false

    func body(content: Content) -> some View {
        content
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 14)
            .blur(radius: appeared ? 0 : 3)
            .onAppear {
                guard !appeared else { return }
                withAnimation(.smooth(duration: 0.42).delay(Double(index) * 0.045)) {
                    appeared = true
                }
            }
    }
}

// MARK: - Health Insight Sheet

struct TodayHealthInsight {
    let intakeKcal: Double
    let burnKcal: Double
    let burnDataQuality: BurnDataQuality
    let exerciseMinutes: Double
    let waterMl: Double
    let recommendedWaterMl: Double
    let sleep: SleepSummary?
    let currentWeightKg: Double?
    let sevenDayWeightDeltaKg: Double?
    let planProgress: Double?

    private var hour: Int {
        Calendar.current.component(.hour, from: Date())
    }

    private var intakeRatio: Double {
        guard burnKcal > 0 else { return 0 }
        return intakeKcal / burnKcal
    }

    private var waterRatio: Double {
        guard recommendedWaterMl > 0 else { return 0 }
        return waterMl / recommendedWaterMl
    }

    private var planProgressPercent: Int {
        Int((min(max(planProgress ?? 0, 0), 1) * 100).rounded())
    }

    private var intakePercent: Int {
        Int((intakeRatio * 100).rounded())
    }

    private var waterPercent: Int {
        Int((waterRatio * 100).rounded())
    }

    private var availableSignalCount: Int {
        [
            intakeKcal > 0,
            burnKcal > 0,
            waterMl > 0,
            exerciseMinutes > 0,
            sleep != nil,
            sevenDayWeightDeltaKg != nil
        ].filter { $0 }.count
    }

    var cards: [HealthGuidanceCard] {
        [
            readinessCard,
            calorieCard,
            hydrationCard,
            trainingCard,
            weightCard,
            dataTrustCard,
            safetyCard
        ]
    }

    private var readinessCard: HealthGuidanceCard {
        if let sleep, sleep.totalHours < 6 {
            return HealthGuidanceCard(
                systemImage: "bed.double.fill",
                title: String(format: FitCycleLocalization.string("healthGuidance.dynamic.recovery.sleepLow.title"), sleep.totalHours),
                message: String(format: FitCycleLocalization.string("healthGuidance.dynamic.recovery.sleepLow.message"), sleep.totalHours),
                tint: Color("TrendIndigoColor")
            )
        }

        if let sleep, sleep.totalHours <= 9 {
            return HealthGuidanceCard(
                systemImage: "checkmark.seal.fill",
                title: String(format: FitCycleLocalization.string("healthGuidance.dynamic.recovery.ready.title"), sleep.totalHours),
                message: String(format: FitCycleLocalization.string("healthGuidance.dynamic.recovery.ready.message"), sleep.totalHours),
                tint: Color("IntakeColor")
            )
        }

        return HealthGuidanceCard(
            systemImage: "moon.zzz.fill",
            title: FitCycleLocalization.string("healthGuidance.dynamic.recovery.noData.title"),
            message: String(format: FitCycleLocalization.string("healthGuidance.dynamic.recovery.noData.message"), Int(exerciseMinutes.rounded())),
            tint: Color("TrendIndigoColor")
        )
    }

    private var calorieCard: HealthGuidanceCard {
        if intakeRatio >= 1.25 {
            return HealthGuidanceCard(
                systemImage: "exclamationmark.triangle.fill",
                title: String(format: FitCycleLocalization.string("healthGuidance.dynamic.calorie.highOver.title"), Int(intakeKcal.rounded()), Int(burnKcal.rounded())),
                message: String(format: FitCycleLocalization.string("healthGuidance.dynamic.calorie.highOver.message"), intakePercent),
                tint: Color("BurnColor")
            )
        }

        if hour >= 18 && intakeRatio < 0.45 {
            return HealthGuidanceCard(
                systemImage: "fork.knife.circle.fill",
                title: String(format: FitCycleLocalization.string("healthGuidance.dynamic.calorie.tooLow.title"), intakePercent),
                message: String(format: FitCycleLocalization.string("healthGuidance.dynamic.calorie.tooLow.message"), Int(intakeKcal.rounded())),
                tint: Color("TrendOrangeColor")
            )
        }

        if intakeRatio >= 0.9 {
            return HealthGuidanceCard(
                systemImage: "gauge.with.dots.needle.67percent",
                title: String(format: FitCycleLocalization.string("healthGuidance.dynamic.calorie.nearLimit.title"), intakePercent),
                message: String(format: FitCycleLocalization.string("healthGuidance.dynamic.calorie.nearLimit.message"), Int(max(burnKcal - intakeKcal, 0).rounded())),
                tint: Color("TrendOrangeColor")
            )
        }

        return HealthGuidanceCard(
            systemImage: "flame.fill",
            title: String(format: FitCycleLocalization.string("healthGuidance.dynamic.calorie.steady.title"), Int(intakeKcal.rounded()), Int(burnKcal.rounded())),
            message: String(format: FitCycleLocalization.string("healthGuidance.dynamic.calorie.steady.message"), max(0, 100 - intakePercent)),
            tint: Color("IntakeColor")
        )
    }

    private var hydrationCard: HealthGuidanceCard {
        if waterRatio < 0.45 && hour >= 14 {
            return HealthGuidanceCard(
                systemImage: "drop.fill",
                title: String(format: FitCycleLocalization.string("healthGuidance.dynamic.hydration.low.title"), Int(waterMl.rounded()), Int(recommendedWaterMl.rounded())),
                message: String(format: FitCycleLocalization.string("healthGuidance.dynamic.hydration.low.message"), waterPercent),
                tint: Color("BMIColor")
            )
        }

        if waterRatio > 1.4 {
            return HealthGuidanceCard(
                systemImage: "drop.degreesign.fill",
                title: String(format: FitCycleLocalization.string("healthGuidance.dynamic.hydration.high.title"), waterPercent),
                message: String(format: FitCycleLocalization.string("healthGuidance.dynamic.hydration.high.message"), Int(waterMl.rounded())),
                tint: Color("TrendBlueColor")
            )
        }

        return HealthGuidanceCard(
            systemImage: "drop.circle.fill",
            title: String(format: FitCycleLocalization.string("healthGuidance.dynamic.hydration.steady.title"), Int(waterMl.rounded()), Int(recommendedWaterMl.rounded())),
            message: String(format: FitCycleLocalization.string("healthGuidance.dynamic.hydration.steady.message"), waterPercent),
            tint: Color("BMIColor")
        )
    }

    private var trainingCard: HealthGuidanceCard {
        if exerciseMinutes >= 45 && intakeRatio < 0.65 {
            return HealthGuidanceCard(
                systemImage: "figure.run.circle.fill",
                title: String(format: FitCycleLocalization.string("healthGuidance.dynamic.training.refuel.title"), Int(exerciseMinutes.rounded())),
                message: String(format: FitCycleLocalization.string("healthGuidance.dynamic.training.refuel.message"), intakePercent),
                tint: Color("BurnColor")
            )
        }

        if let sleep, sleep.totalHours < 6 {
            return HealthGuidanceCard(
                systemImage: "figure.walk.motion",
                title: String(format: FitCycleLocalization.string("healthGuidance.dynamic.training.recovery.title"), sleep.totalHours),
                message: String(format: FitCycleLocalization.string("healthGuidance.dynamic.training.recovery.message"), Int(exerciseMinutes.rounded())),
                tint: Color("TrendIndigoColor")
            )
        }

        if exerciseMinutes <= 0 {
            return HealthGuidanceCard(
                systemImage: "figure.walk.circle.fill",
                title: FitCycleLocalization.string("healthGuidance.dynamic.training.start.title"),
                message: String(format: FitCycleLocalization.string("healthGuidance.dynamic.training.start.message"), hour),
                tint: Color("BurnColor")
            )
        }

        return HealthGuidanceCard(
            systemImage: "figure.strengthtraining.traditional",
            title: String(format: FitCycleLocalization.string("healthGuidance.dynamic.training.steady.title"), Int(exerciseMinutes.rounded())),
            message: String(format: FitCycleLocalization.string("healthGuidance.dynamic.training.steady.message"), Int(exerciseMinutes.rounded())),
            tint: Color("BurnColor")
        )
    }

    private var weightCard: HealthGuidanceCard {
        guard let sevenDayWeightDeltaKg else {
            return HealthGuidanceCard(
                systemImage: "scalemass.fill",
                title: currentWeightKg.map { String(format: FitCycleLocalization.string("healthGuidance.dynamic.weight.noTrend.title"), $0) }
                    ?? FitCycleLocalization.string("healthGuidance.dynamic.weight.noData.title"),
                message: FitCycleLocalization.string("healthGuidance.dynamic.weight.noData.message"),
                tint: Color("WeightColor")
            )
        }

        if abs(sevenDayWeightDeltaKg) >= 1.2 {
            let sign = sevenDayWeightDeltaKg > 0 ? "+" : ""
            return HealthGuidanceCard(
                systemImage: "scalemass.fill",
                title: String(format: FitCycleLocalization.string("healthGuidance.dynamic.weight.fluctuation.title"), sign, sevenDayWeightDeltaKg),
                message: String(format: FitCycleLocalization.string("healthGuidance.dynamic.weight.fluctuation.message"), abs(sevenDayWeightDeltaKg)),
                tint: Color("WeightColor")
            )
        }

        if let planProgress, planProgress > 0.75 {
            return HealthGuidanceCard(
                systemImage: "flag.checkered.circle.fill",
                title: String(format: FitCycleLocalization.string("healthGuidance.dynamic.weight.finish.title"), planProgressPercent),
                message: String(format: FitCycleLocalization.string("healthGuidance.dynamic.weight.finish.message"), planProgressPercent),
                tint: Color("WeightColor")
            )
        }

        let sign = sevenDayWeightDeltaKg > 0 ? "+" : ""
        return HealthGuidanceCard(
            systemImage: "chart.line.uptrend.xyaxis.circle.fill",
            title: String(format: FitCycleLocalization.string("healthGuidance.dynamic.weight.trend.title"), sign, sevenDayWeightDeltaKg),
            message: String(format: FitCycleLocalization.string("healthGuidance.dynamic.weight.trend.message"), abs(sevenDayWeightDeltaKg)),
            tint: Color("WeightColor")
        )
    }

    private var dataTrustCard: HealthGuidanceCard {
        HealthGuidanceCard(
            systemImage: burnDataQuality.systemImage,
            title: FitCycleLocalization.string(burnDataQuality.labelKey),
            message: String(format: FitCycleLocalization.string("healthGuidance.dynamic.data.message"), availableSignalCount)
                + " "
                + FitCycleLocalization.string(burnDataQuality.messageKey),
            tint: burnDataQuality.tint
        )
    }

    private var safetyCard: HealthGuidanceCard {
        HealthGuidanceCard(
            systemImage: "cross.case.fill",
            title: String(format: FitCycleLocalization.string("healthGuidance.dynamic.safety.title"), planProgressPercent),
            message: String(format: FitCycleLocalization.string("healthGuidance.dynamic.safety.message"), planProgressPercent),
            tint: Color("TrendOrangeColor")
        )
    }

    var medicalBoundaryCard: HealthGuidanceCard {
        HealthGuidanceCard(
            systemImage: "cross.case.fill",
            title: String(format: FitCycleLocalization.string("healthGuidance.dynamic.medical.title"), availableSignalCount),
            message: FitCycleLocalization.string("healthGuidance.dynamic.medical.message"),
            tint: Color("TrendOrangeColor")
        )
    }
}

private struct TodayGreetingHeader: View {
    let greeting: String

    var body: some View {
        Text(greeting)
            .font(.system(size: 34, weight: .bold, design: .default))
            .foregroundStyle(.primary)
            .lineLimit(2)
            .minimumScaleFactor(0.72)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
            .padding(.top, 6)
    }
}

struct HealthGuidanceCard: Identifiable {
    let id = UUID()
    let systemImage: String
    let title: String
    let message: String
    let tint: Color
}

struct TodayHealthInsightSheet: View {
    let insight: TodayHealthInsight
    @Environment(\.dismiss) private var dismiss
    @State private var animateIn = false
    @State private var doneHapticTrigger = 0

    private var heroTint: Color {
        if insight.intakeKcal > insight.burnKcal * 1.12 { return Color("BurnColor") }
        if insight.waterMl < insight.recommendedWaterMl * 0.45 { return Color("BMIColor") }
        if let sleep = insight.sleep, sleep.totalHours < 6 { return Color("TrendIndigoColor") }
        return Color("IntakeColor")
    }

    private var todayStatusKey: LocalizedStringKey {
        if insight.intakeKcal > insight.burnKcal * 1.12 { return "healthGuidance.hero.status.over" }
        if insight.waterMl < insight.recommendedWaterMl * 0.45 { return "healthGuidance.hero.status.hydration" }
        if let sleep = insight.sleep, sleep.totalHours < 6 { return "healthGuidance.hero.status.recovery" }
        return "healthGuidance.hero.status.steady"
    }

    private var todayHeadlineKey: LocalizedStringKey {
        if insight.intakeKcal > insight.burnKcal * 1.12 { return "healthGuidance.hero.headline.over" }
        if insight.waterMl < insight.recommendedWaterMl * 0.45 { return "healthGuidance.hero.headline.hydration" }
        if let sleep = insight.sleep, sleep.totalHours < 6 { return "healthGuidance.hero.headline.recovery" }
        return "healthGuidance.hero.headline.steady"
    }

    private var todaySubheadlineKey: LocalizedStringKey {
        if insight.intakeKcal > insight.burnKcal * 1.12 { return "healthGuidance.hero.subheadline.over" }
        if insight.waterMl < insight.recommendedWaterMl * 0.45 { return "healthGuidance.hero.subheadline.hydration" }
        if let sleep = insight.sleep, sleep.totalHours < 6 { return "healthGuidance.hero.subheadline.recovery" }
        return "healthGuidance.hero.subheadline.steady"
    }

    private var fatLossAdviceKey: LocalizedStringKey {
        if insight.intakeKcal > insight.burnKcal * 1.12 { return "healthGuidance.hero.fatLossAdvice.over" }
        if insight.waterMl < insight.recommendedWaterMl * 0.45 { return "healthGuidance.hero.fatLossAdvice.hydration" }
        if let sleep = insight.sleep, sleep.totalHours < 6 { return "healthGuidance.hero.fatLossAdvice.recovery" }
        return "healthGuidance.hero.fatLossAdvice.steady"
    }

    private var intakeProgress: Double {
        guard insight.burnKcal > 0 else { return 0 }
        return min(max(insight.intakeKcal / insight.burnKcal, 0), 1.35)
    }

    private var waterProgress: Double {
        guard insight.recommendedWaterMl > 0 else { return 0 }
        return min(max(insight.waterMl / insight.recommendedWaterMl, 0), 1.35)
    }

    private var planProgress: Double {
        min(max(insight.planProgress ?? 0, 0), 1)
    }

    private var todayCards: [HealthGuidanceCard] {
        Array(insight.cards.prefix(4))
    }

    private var currentCards: [HealthGuidanceCard] {
        [insight.cards[safe: 4], insight.cards[safe: 5]].compactMap { $0 }
    }

    private var cycleCards: [HealthGuidanceCard] {
        [insight.cards[safe: 6]].compactMap { $0 }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: FitCycleLayout.cardVerticalSpacing) {
                    heroCard
                        .offset(y: animateIn ? 0 : 12)
                        .opacity(animateIn ? 1 : 0)

                    metricStrip
                        .offset(y: animateIn ? 0 : 14)
                        .opacity(animateIn ? 1 : 0)

                    guidanceSection(
                        title: "healthGuidance.section.today",
                        subtitle: "healthGuidance.section.today.subtitle",
                        cards: todayCards
                    )

                    guidanceSection(
                        title: "healthGuidance.section.current",
                        subtitle: "healthGuidance.section.current.subtitle",
                        cards: currentCards
                    )

                    guidanceSection(
                        title: "healthGuidance.section.cycle",
                        subtitle: "healthGuidance.section.cycle.subtitle",
                        cards: cycleCards
                    )

                    safetyFooter
                }
                .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
                .padding(.top, 14)
                .padding(.bottom, FitCycleLayout.pageVerticalPadding)
            }
            .scrollIndicators(.hidden)
            .background(Color(.systemGroupedBackground))
            .navigationTitle("today.insights.title")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                withAnimation(.spring(response: 0.48, dampingFraction: 0.82)) {
                    animateIn = true
                }
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("common.done") {
                        doneHapticTrigger += 1
                        dismiss()
                    }
                    .font(.body.weight(.semibold))
                }
            }
            .sensoryFeedback(.impact(weight: .light), trigger: doneHapticTrigger)
        }
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(alignment: .top, spacing: 16) {
                ZStack {
                    TimelineView(.animation(minimumInterval: 1.8)) { timeline in
                        let phase = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3.6) / 3.6
                        Circle()
                            .stroke(heroTint.opacity(0.18), lineWidth: 10)
                            .scaleEffect(animateIn ? 1 + phase * 0.16 : 0.92)
                            .opacity(animateIn ? 0.8 - phase * 0.55 : 0)
                    }

                    Image(systemName: "heart.text.square.fill")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 72, height: 72)
                        .background(heroTint, in: RoundedRectangle(cornerRadius: 23, style: .continuous))
                        .shadow(color: heroTint.opacity(0.25), radius: 18, x: 0, y: 10)
                }
                .frame(width: 90, height: 90)

                VStack(alignment: .leading, spacing: 9) {
                    Text("healthGuidance.hero.eyebrow")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(heroTint)
                    Text(todayHeadlineKey)
                        .font(.title.weight(.bold))
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(todaySubheadlineKey)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .layoutPriority(1)
            }

            HStack(spacing: 10) {
                HealthGuidancePill(
                    icon: "calendar",
                    title: "healthGuidance.scope.today",
                    value: todayStatusKey,
                    tint: heroTint
                )
                HealthGuidancePill(
                    icon: "clock.arrow.circlepath",
                    title: "healthGuidance.scope.current",
                    value: "healthGuidance.scope.current.value",
                    tint: Color("TrendBlueColor")
                )
            }

            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(heroTint)
                    .frame(width: 38, height: 38)
                    .background(heroTint.opacity(0.12), in: RoundedRectangle(cornerRadius: 13, style: .continuous))

                VStack(alignment: .leading, spacing: 5) {
                    Text("healthGuidance.hero.monitoring.title")
                        .font(.subheadline.weight(.semibold))
                    Text(fatLossAdviceKey)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .layoutPriority(1)
            }
            .padding(14)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: FitCycleLayout.insetPanelRadius, style: .continuous))
        }
        .padding(24)
        .background {
            RoundedRectangle(cornerRadius: FitCycleLayout.emphasizedCardRadius, style: .continuous)
                .fill(.regularMaterial)
                .overlay(alignment: .topTrailing) {
                    Circle()
                        .fill(heroTint.opacity(0.18))
                        .frame(width: 210, height: 210)
                        .blur(radius: 52)
                        .offset(x: 62, y: -82)
                }
                .overlay(alignment: .bottomLeading) {
                    Circle()
                        .fill(Color("TrendBlueColor").opacity(0.10))
                        .frame(width: 180, height: 180)
                        .blur(radius: 48)
                        .offset(x: -66, y: 66)
                }
        }
        .clipShape(RoundedRectangle(cornerRadius: FitCycleLayout.emphasizedCardRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: FitCycleLayout.emphasizedCardRadius, style: .continuous)
                .stroke(heroTint.opacity(0.18), lineWidth: 1)
        }
    }

    private var metricStrip: some View {
        HStack(spacing: 10) {
            HealthGuidanceMetricCard(
                title: "healthGuidance.metric.intake",
                value: "\(Int(insight.intakeKcal.rounded()))",
                unit: "today.hero.unit.kcal",
                progress: intakeProgress,
                tint: intakeProgress > 1 ? Color("BurnColor") : Color("IntakeColor")
            )
            HealthGuidanceMetricCard(
                title: "healthGuidance.metric.water",
                value: "\(Int(insight.waterMl.rounded()))",
                unit: "ml",
                progress: waterProgress,
                tint: Color("BMIColor")
            )
            HealthGuidanceMetricCard(
                title: "healthGuidance.metric.cycle",
                value: "\(Int((planProgress * 100).rounded()))%",
                unit: "healthGuidance.metric.progress",
                progress: planProgress,
                tint: Color("WeightColor")
            )
        }
    }

    private func guidanceSection(title: LocalizedStringKey, subtitle: LocalizedStringKey, cards: [HealthGuidanceCard]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline.weight(.semibold))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 2)

            LazyVStack(spacing: 10) {
                ForEach(Array(cards.enumerated()), id: \.element.id) { index, card in
                    HealthGuidanceActionCard(card: card, delay: Double(index) * 0.04, animateIn: animateIn)
                }
            }
        }
    }

    private var safetyFooter: some View {
        HealthGuidanceActionCard(
            card: insight.medicalBoundaryCard,
            delay: 0,
            animateIn: animateIn
        )
    }
}

private struct HealthGuidancePill: View {
    let icon: String
    let title: LocalizedStringKey
    let value: LocalizedStringKey
    let tint: Color

    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: icon)
                .font(.caption.weight(.bold))
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tint.opacity(0.10), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
    }
}

private struct HealthGuidanceMetricCard: View {
    let title: LocalizedStringKey
    let value: String
    let unit: LocalizedStringKey
    let progress: Double
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.78)

            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(.system(.title3, design: .rounded, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(tint)
                    .contentTransition(.numericText())
                Text(unit)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(tint.opacity(0.72))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }

            GeometryReader { proxy in
                Capsule()
                    .fill(Color(.systemFill))
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(tint)
                            .frame(width: proxy.size.width * min(progress, 1))
                    }
            }
            .frame(height: 5)
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
        .fitCycleCard()
    }
}

private struct HealthGuidanceActionCard: View {
    let card: HealthGuidanceCard
    let delay: Double
    let animateIn: Bool
    private let iconColumnWidth: CGFloat = 108
    private let iconCircleSize: CGFloat = 44

    var body: some View {
        HStack(alignment: .center, spacing: 0) {
            iconView
                .frame(width: iconColumnWidth, alignment: .center)

            textView
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.leading, 10)
        .padding(.trailing, 18)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, minHeight: 108, maxHeight: 108, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: FitCycleLayout.cardRadius, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
                .overlay(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(card.tint)
                        .frame(width: 4)
                        .padding(.vertical, 14)
                }
        }
        .clipShape(RoundedRectangle(cornerRadius: FitCycleLayout.cardRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: FitCycleLayout.cardRadius, style: .continuous)
                .stroke(card.tint.opacity(0.10), lineWidth: 1)
        }
        .offset(y: animateIn ? 0 : 10)
        .opacity(animateIn ? 1 : 0)
        .animation(.spring(response: 0.42, dampingFraction: 0.86).delay(delay), value: animateIn)
    }

    private var iconView: some View {
        ZStack {
            Circle()
                .fill(card.tint.opacity(0.14))
                .frame(width: iconCircleSize, height: iconCircleSize)
            Image(systemName: card.systemImage)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(card.tint)
        }
    }

    private var textView: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(card.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.82)

            Text(card.message)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineSpacing(1)
                .lineLimit(2)
                .minimumScaleFactor(0.82)
        }
    }
}

private extension Array {
    subscript(safe index: Index) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

private extension BurnDataQuality {
    var tint: Color {
        switch self {
        case .liveMeasured, .historyMeasured:
            return Color("IntakeColor")
        case .partialMeasured:
            return Color("TrendBlueColor")
        case .estimated:
            return Color("TrendOrangeColor")
        }
    }
}

// MARK: - Date Review Sheet

private struct TodayDateReviewSheet: View {
    let profile: UserProfile?
    let plan: Plan?

    @Query(sort: \FoodEntry.date) private var foodEntries: [FoodEntry]
    @Query(sort: \ExerciseEntry.date) private var exerciseEntries: [ExerciseEntry]
    @Query(sort: \WaterEntry.date) private var waterEntries: [WaterEntry]
    @Query(sort: \WeightEntry.date, order: .reverse) private var weightEntries: [WeightEntry]
    @Environment(HealthDataSnapshot.self) private var healthSnapshot
    @Environment(\.dismiss) private var dismiss
    @State private var selectedDate: Date
    @State private var animateIn = false
    @State private var selectionFeedback = 0

    private let engine = CalculationEngine()

    init(initialDate: Date, profile: UserProfile?, plan: Plan?) {
        self.profile = profile
        self.plan = plan
        _selectedDate = State(initialValue: initialDate)
    }

    private var dayFood: [FoodEntry] {
        foodEntries.filter { Calendar.current.isDate($0.date, inSameDayAs: selectedDate) }
    }

    private var dayExercise: [ExerciseEntry] {
        exerciseEntries.filter { Calendar.current.isDate($0.date, inSameDayAs: selectedDate) }
    }

    private var dayWater: [WaterEntry] {
        waterEntries.filter { Calendar.current.isDate($0.date, inSameDayAs: selectedDate) }
    }

    private var totalIntakeKcal: Double {
        dayFood.reduce(0) { $0 + $1.kcal }
    }

    private var totalExerciseMinutes: Double {
        dayExercise.reduce(0) { $0 + $1.durationMinutes }
    }

    private var totalWaterMl: Double {
        dayWater.reduce(0) { $0 + $1.milliliters }
    }

    private var currentWeightKg: Double {
        weightForSelectedDate?.weightKg ?? plan?.startWeightKg ?? 65
    }

    private var weightForSelectedDate: WeightEntry? {
        let end = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: selectedDate)) ?? selectedDate
        return weightEntries.first { $0.date < end }
    }

    private var sameDayWeight: WeightEntry? {
        weightEntries.first { Calendar.current.isDate($0.date, inSameDayAs: selectedDate) }
    }

    private var totalBurnKcal: Double {
        guard let profile else { return 2000 }
        return healthSnapshot.displayTotalBurn(for: selectedDate, profile: profile, currentWeightKg: currentWeightKg)
    }

    private var deficitKcal: Double {
        totalBurnKcal - totalIntakeKcal
    }

    private var recommendedWaterMl: Double {
        guard let profile else { return 2000 }
        let base = currentWeightKg * 35
        let activityBonus: Double
        switch profile.activityLevel {
        case .sedentary: activityBonus = 0
        case .light: activityBonus = 200
        case .moderate: activityBonus = 400
        case .active: activityBonus = 600
        }
        return min(max(base + activityBonus, 1500), 4000)
    }

    private var waterRatio: Double {
        recommendedWaterMl > 0 ? totalWaterMl / recommendedWaterMl : 0
    }

    private var intakeRatio: Double {
        totalBurnKcal > 0 ? totalIntakeKcal / totalBurnKcal : 0
    }

    private var planProgress: Double? {
        guard let plan else { return nil }
        let days = Calendar.current.dateComponents([.day], from: plan.startDate, to: selectedDate).day ?? 0
        return min(max(Double(days) / Double(plan.duration.days), 0), 1)
    }

    private var heroTint: Color {
        if deficitKcal < -250 { return Color("BurnColor") }
        if totalWaterMl > 0 && waterRatio < 0.45 { return Color("BMIColor") }
        if deficitKcal > 400 { return Color("MilestoneColor") }
        return Color("IntakeColor")
    }

    private var heroStatusKey: LocalizedStringKey {
        if deficitKcal < -250 { return "today.dateReview.status.over" }
        if totalWaterMl > 0 && waterRatio < 0.45 { return "today.dateReview.status.waterLow" }
        if deficitKcal > 400 { return "today.dateReview.status.deficit" }
        return "today.dateReview.status.steady"
    }

    private var heroMessageKey: LocalizedStringKey {
        if dayFood.isEmpty && dayExercise.isEmpty && dayWater.isEmpty && sameDayWeight == nil {
            return "today.dateReview.message.empty"
        }
        if deficitKcal < -250 { return "today.dateReview.message.over" }
        if totalWaterMl > 0 && waterRatio < 0.45 { return "today.dateReview.message.waterLow" }
        if deficitKcal > 400 { return "today.dateReview.message.deficit" }
        return "today.dateReview.message.steady"
    }

    private var formattedSelectedDate: String {
        FitCycleLocalization.formattedMonthDay(selectedDate, includeYear: true)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: FitCycleLayout.cardVerticalSpacing) {
                    heroCard
                        .offset(y: animateIn ? 0 : 12)
                        .opacity(animateIn ? 1 : 0)

                    quickDateBar
                        .offset(y: animateIn ? 0 : 14)
                        .opacity(animateIn ? 1 : 0)

                    datePickerCard

                    metricGrid

                    interpretationCard
                }
                .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
                .padding(.top, 14)
                .padding(.bottom, FitCycleLayout.pageVerticalPadding)
            }
            .scrollIndicators(.hidden)
            .background(Color(.systemGroupedBackground))
            .navigationTitle("today.dateReview.title")
            .navigationBarTitleDisplayMode(.inline)
            .sensoryFeedback(.selection, trigger: selectionFeedback)
            .onAppear {
                withAnimation(.spring(response: 0.48, dampingFraction: 0.84)) {
                    animateIn = true
                }
            }
            .onChange(of: selectedDate) { _, _ in
                selectionFeedback += 1
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("common.done") { dismiss() }
                        .font(.body.weight(.semibold))
                }
            }
        }
    }

    private var heroCard: some View {
        TodayDateGlassPanel(tint: heroTint, cornerRadius: FitCycleLayout.emphasizedCardRadius, padding: 22) {
            HStack(alignment: .top, spacing: 16) {
                ZStack {
                    TimelineView(.animation(minimumInterval: 1.6)) { timeline in
                        let phase = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3.2) / 3.2
                        Circle()
                            .stroke(heroTint.opacity(0.16), lineWidth: 9)
                            .scaleEffect(animateIn ? 1 + phase * 0.18 : 0.92)
                            .opacity(animateIn ? 0.82 - phase * 0.54 : 0)
                    }

                    Image(systemName: "calendar.day.timeline.left")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 70, height: 70)
                        .background(heroTint, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .shadow(color: heroTint.opacity(0.24), radius: 18, x: 0, y: 10)
                }
                .frame(width: 88, height: 88)

                VStack(alignment: .leading, spacing: 8) {
                    Text("today.dateReview.eyebrow")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(heroTint)
                    Text(formattedSelectedDate)
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)
                    Text(heroStatusKey)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(heroTint)
                    Text(heroMessageKey)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .layoutPriority(1)
            }
        }
    }

    @ViewBuilder
    private var quickDateBar: some View {
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 12) {
                quickDateButtons
            }
        } else {
            quickDateButtons
        }
    }

    private var quickDateButtons: some View {
        HStack(spacing: 10) {
            quickDateButton(title: "date.today", daysFromToday: 0)
            quickDateButton(title: "date.yesterday", daysFromToday: -1)
        }
    }

    private func quickDateButton(title: LocalizedStringKey, daysFromToday: Int) -> some View {
        Button {
            guard let date = Calendar.current.date(byAdding: .day, value: daysFromToday, to: Date()) else { return }
            withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
                selectedDate = date
            }
        } label: {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(isQuickDateSelected(daysFromToday) ? Color.accentColor : .secondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
        }
        .buttonStyle(.plain)
        .modifier(TodayDateInteractiveGlass(tint: isQuickDateSelected(daysFromToday) ? Color.accentColor : Color(.systemGray), cornerRadius: 18))
    }

    private func isQuickDateSelected(_ daysFromToday: Int) -> Bool {
        guard let date = Calendar.current.date(byAdding: .day, value: daysFromToday, to: Date()) else { return false }
        return Calendar.current.isDate(selectedDate, inSameDayAs: date)
    }

    private var datePickerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("today.dateReview.pickDate", systemImage: "calendar")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)

            DatePicker(
                "",
                selection: $selectedDate,
                in: ...Date(),
                displayedComponents: [.date]
            )
            .datePickerStyle(.graphical)
            .labelsHidden()
            .environment(\.locale, FitCycleLocalization.preferredLocale)
        }
        .padding(FitCycleLayout.compactCardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
        .offset(y: animateIn ? 0 : 16)
        .opacity(animateIn ? 1 : 0)
        .animation(.spring(response: 0.46, dampingFraction: 0.86).delay(0.04), value: animateIn)
    }

    private var metricGrid: some View {
        LazyVGrid(
            columns: [
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12)
            ],
            spacing: 12
        ) {
            TodayDateMetricCard(
                title: "today.dateReview.metric.balance",
                value: "\(Int(abs(deficitKcal).rounded()))",
                unit: FitCycleLocalization.string("today.unit.kcal"),
                footnote: deficitKcal >= 0 ? "today.dateReview.metric.balance.deficit" : "today.dateReview.metric.balance.over",
                systemImage: deficitKcal >= 0 ? "flame.fill" : "exclamationmark.triangle.fill",
                tint: deficitKcal >= 0 ? Color("MilestoneColor") : Color("BurnColor"),
                progress: min(abs(deficitKcal) / 900, 1)
            )

            TodayDateMetricCard(
                title: "today.dateReview.metric.intake",
                value: "\(Int(totalIntakeKcal.rounded()))",
                unit: FitCycleLocalization.string("today.unit.kcal"),
                footnote: "today.dateReview.metric.intake.note",
                systemImage: "fork.knife",
                tint: intakeRatio > 1 ? Color("BurnColor") : Color("IntakeColor"),
                progress: min(intakeRatio, 1)
            )

            TodayDateMetricCard(
                title: "today.dateReview.metric.water",
                value: String(format: "%.1f", totalWaterMl / 1000),
                unit: FitCycleLocalization.string("today.unit.liter"),
                footnote: "today.dateReview.metric.water.note",
                systemImage: "drop.fill",
                tint: Color("BMIColor"),
                progress: min(waterRatio, 1)
            )

            TodayDateMetricCard(
                title: "today.dateReview.metric.weight",
                value: weightValueText,
                unit: weightUnitText,
                footnote: sameDayWeight == nil ? "today.dateReview.metric.weight.latest" : "today.dateReview.metric.weight.logged",
                systemImage: "scalemass.fill",
                tint: Color("WeightColor"),
                progress: planProgress ?? 0
            )
        }
        .offset(y: animateIn ? 0 : 18)
        .opacity(animateIn ? 1 : 0)
        .animation(.spring(response: 0.46, dampingFraction: 0.86).delay(0.08), value: animateIn)
    }

    private var interpretationCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(heroTint.opacity(0.14))
                        .frame(width: 44, height: 44)
                    Image(systemName: "point.3.connected.trianglepath.dotted")
                        .font(.callout.weight(.bold))
                        .foregroundStyle(heroTint)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("today.dateReview.interpretation.title")
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("today.dateReview.interpretation.subtitle")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineSpacing(1.5)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .layoutPriority(1)
            }

            VStack(spacing: 10) {
                TodayDateFactRow(
                    icon: "figure.walk.motion",
                    title: "today.dateReview.fact.exercise",
                    value: String(format: FitCycleLocalization.string("today.dateReview.fact.exercise.format"), Int(totalExerciseMinutes.rounded()), dayExercise.count),
                    tint: Color("BurnColor")
                )
                TodayDateFactRow(
                    icon: "list.bullet.clipboard.fill",
                    title: "today.dateReview.fact.records",
                    value: String(format: FitCycleLocalization.string("today.dateReview.fact.records.format"), dayFood.count, dayWater.count),
                    tint: Color("TrendBlueColor")
                )
                TodayDateFactRow(
                    icon: "calendar.badge.clock",
                    title: "today.dateReview.fact.cycle",
                    value: cycleFactText,
                    tint: Color("IntakeColor")
                )
            }
        }
        .padding(FitCycleLayout.compactCardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
        .overlay {
            RoundedRectangle(cornerRadius: FitCycleLayout.cardRadius, style: .continuous)
                .stroke(heroTint.opacity(0.12), lineWidth: 1)
        }
        .offset(y: animateIn ? 0 : 20)
        .opacity(animateIn ? 1 : 0)
        .animation(.spring(response: 0.46, dampingFraction: 0.86).delay(0.12), value: animateIn)
    }

    private var weightValueText: String {
        guard let entry = weightForSelectedDate else { return "--" }
        let unit = profile?.preferredWeightUnit ?? .kilogram
        return String(format: "%.1f", unit.displayValue(fromKg: entry.weightKg))
    }

    private var weightUnitText: String {
        profile?.preferredWeightUnit.symbol ?? "kg"
    }

    private var cycleFactText: String {
        guard let plan else {
            return FitCycleLocalization.string("today.dateReview.fact.cycle.none")
        }
        let day = max(1, (Calendar.current.dateComponents([.day], from: plan.startDate, to: selectedDate).day ?? 0) + 1)
        return String(format: FitCycleLocalization.string("today.dateReview.fact.cycle.format"), min(day, plan.duration.days), plan.duration.days)
    }
}

private struct TodayDateMetricCard: View {
    let title: LocalizedStringKey
    let value: String
    let unit: String
    let footnote: LocalizedStringKey
    let systemImage: String
    let tint: Color
    let progress: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 7) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(tint.opacity(0.14))
                        .frame(width: 24, height: 24)
                    Image(systemName: systemImage)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(tint)
                }
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(.system(.title2, design: .rounded, weight: .bold))
                    .foregroundStyle(tint)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.62)
                    .contentTransition(.numericText())
                Text(unit)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(tint.opacity(0.72))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }

            TodayAnimatedProgressBar(value: progress, tint: tint)

            Text(footnote)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .minimumScaleFactor(0.82)
        }
        .padding(15)
        .frame(maxWidth: .infinity, minHeight: 148, maxHeight: 148, alignment: .center)
        .background {
            RoundedRectangle(cornerRadius: FitCycleLayout.cardRadius, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
                .overlay(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(tint)
                        .frame(width: 3)
                        .padding(.vertical, 18)
                }
        }
        .clipShape(RoundedRectangle(cornerRadius: FitCycleLayout.cardRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: FitCycleLayout.cardRadius, style: .continuous)
                .stroke(tint.opacity(0.10), lineWidth: 1)
        }
    }
}

private struct TodayDateFactRow: View {
    let icon: String
    let title: LocalizedStringKey
    let value: String
    let tint: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.caption.weight(.bold))
                .foregroundStyle(tint)
                .frame(width: 32, height: 32)
                .background(tint.opacity(0.13), in: RoundedRectangle(cornerRadius: 11, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)
            }
            .layoutPriority(1)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: FitCycleLayout.insetPanelRadius, style: .continuous)
                .fill(tint.opacity(0.08))
        }
    }
}

private struct TodayDateGlassPanel<Content: View>: View {
    let tint: Color
    let cornerRadius: CGFloat
    let padding: CGFloat
    @ViewBuilder let content: () -> Content

    var body: some View {
        if #available(iOS 26.0, *) {
            content()
                .padding(padding)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(.regularMaterial)
                        .overlay(alignment: .topTrailing) {
                            Circle()
                                .fill(tint.opacity(0.16))
                                .frame(width: 190, height: 190)
                                .blur(radius: 48)
                                .offset(x: 62, y: -78)
                        }
                }
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .glassEffect(.regular.tint(tint.opacity(0.08)), in: .rect(cornerRadius: cornerRadius))
        } else {
            content()
                .padding(padding)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(tint.opacity(0.14), lineWidth: 1)
                }
        }
    }
}

private struct TodayDateInteractiveGlass: ViewModifier {
    let tint: Color
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
                .glassEffect(.regular.tint(tint.opacity(0.08)).interactive(), in: .rect(cornerRadius: cornerRadius))
        } else {
            content
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        }
    }
}

// MARK: - Calorie Ring Card

private struct CalorieRingCard: View {
    let intakeKcal: Double
    let intakeLimit: Double
    let burnDataQuality: BurnDataQuality

    @ScaledMetric(relativeTo: .largeTitle) private var metricFontSize: CGFloat = 44
    @ScaledMetric(relativeTo: .body) private var ringSize: CGFloat = 108

    private var ratio: Double     { intakeLimit > 0 ? intakeKcal / intakeLimit : 0 }
    private var remaining: Double { intakeLimit - intakeKcal }
    private var isOver: Bool      { intakeKcal > intakeLimit }
    private var progressPercent: Int { Int((min(max(ratio, 0), 1.5) * 100).rounded()) }

    private enum ThresholdStage: Int {
        case fresh
        case steady
        case close
        case over
    }

    private var thresholdStage: ThresholdStage {
        if isOver { return .over }
        if ratio >= 0.8 { return .close }
        if ratio <= 0.08 { return .fresh }
        return .steady
    }

    // Color shared between ring arc and center number — computed from raw ratio so they stay in sync.
    // 0–50% green, 50–80% orange, ≥80% red.
    private var ringColor: Color {
        if ratio >= 0.8 { return Color("IntakeDangerColor") }
        if ratio >= 0.5 { return Color("BurnColor") }
        return Color("IntakeColor")
    }

    private var statusKey: LocalizedStringKey {
        if isOver { return "today.hero.status.over" }
        if ratio >= 0.8 { return "today.hero.status.close" }
        if ratio <= 0.08 { return "today.hero.status.fresh" }
        return "today.hero.status.onTrack"
    }

    private var encouragementKey: LocalizedStringKey {
        if isOver { return "today.hero.encouragement.over" }
        if ratio >= 0.8 { return "today.hero.encouragement.close" }
        if ratio <= 0.08 { return "today.hero.encouragement.fresh" }
        return "today.hero.encouragement.onTrack"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("today.hero.title")
                        .font(.title3.weight(.semibold))
                        .fitCycleCompactText(lines: 1, minimumScale: 0.82)
                    Text("today.hero.subtitle")
                        .font(FitCycleTypography.caption)
                        .foregroundStyle(.secondary)
                        .fitCycleCompactText(lines: 2, minimumScale: 0.82)
                }
                .layoutPriority(1)

                Spacer()

                Label {
                    Text(statusKey)
                        .fitCycleCompactText(lines: 1, minimumScale: 0.74)
                } icon: {
                    Image(systemName: isOver ? "exclamationmark.circle.fill" : "sparkles")
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(ringColor)
                .padding(.horizontal, FitCycleLayout.pillHorizontalPadding)
                .padding(.vertical, FitCycleLayout.pillVerticalPadding)
                .background(ringColor.opacity(0.12), in: Capsule())
            }

            HStack(alignment: .center, spacing: 12) {
                ZStack {
                    CalorieRing(ratio: ratio, ringColor: ringColor)
                        .frame(width: min(ringSize, 116), height: min(ringSize, 116))

                    VStack(spacing: 2) {
                        Text("\(progressPercent)%")
                            .font(.system(.title3, design: .rounded, weight: .bold))
                            .monospacedDigit()
                            .foregroundStyle(ringColor)
                            .contentTransition(.numericText())
                            .animation(.snappy(duration: 0.28), value: progressPercent)
                        Text("today.hero.progress.used")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text(isOver ? "today.hero.metric.over" : "today.hero.metric.remaining")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                        .fitCycleCompactText(lines: 1, minimumScale: 0.74)

                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("\(Int(abs(remaining).rounded()))")
                            .font(.system(size: metricFontSize, weight: .bold, design: .rounded))
                            .lineLimit(1)
                            .minimumScaleFactor(0.54)
                            .allowsTightening(true)
                            .monospacedDigit()
                            .foregroundStyle(ringColor)
                            .contentTransition(.numericText())
                            .animation(.snappy(duration: 0.28), value: Int(abs(remaining).rounded()))
                            .layoutPriority(2)
                        Text("today.hero.unit.kcal")
                            .font(.title3.weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                            .foregroundStyle(ringColor.opacity(0.78))
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                    Text(String(format: FitCycleLocalization.string("today.hero.budget.format"), Int(intakeLimit.rounded())))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fitCycleCompactText(lines: 1, minimumScale: 0.78)

                    Label {
                        Text(FitCycleLocalization.string(burnDataQuality.labelKey))
                            .fitCycleCompactText(lines: 1, minimumScale: 0.76)
                    } icon: {
                        Image(systemName: burnDataQuality.systemImage)
                    }
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(burnDataQuality.tint)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(burnDataQuality.tint.opacity(0.11), in: Capsule())
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .layoutPriority(1)
            }

            HStack(alignment: .top, spacing: 10) {
                Image(systemName: isOver ? "arrow.uturn.left.circle.fill" : "checkmark.seal.fill")
                    .foregroundStyle(ringColor)
                Text(encouragementKey)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fitCycleCompactText(lines: 2, minimumScale: 0.82)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: FitCycleLayout.insetPanelRadius, style: .continuous))
        }
        .padding(FitCycleLayout.emphasizedCardPadding)
        .frame(maxWidth: .infinity)
        .background {
            RoundedRectangle(cornerRadius: FitCycleLayout.emphasizedCardRadius, style: .continuous)
                .fill(.regularMaterial)
                .overlay(alignment: .topLeading) {
                    Circle()
                        .fill(ringColor.opacity(0.16))
                        .frame(width: 220, height: 220)
                        .blur(radius: 42)
                        .offset(x: -70, y: -90)
                }
                .overlay(alignment: .bottomTrailing) {
                    Circle()
                        .fill(Color("BMIColor").opacity(0.10))
                        .frame(width: 180, height: 180)
                        .blur(radius: 46)
                        .offset(x: 70, y: 70)
                }
        }
        .clipShape(RoundedRectangle(cornerRadius: FitCycleLayout.emphasizedCardRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: FitCycleLayout.emphasizedCardRadius, style: .continuous)
                .stroke(isOver ? ringColor.opacity(0.58) : .white.opacity(0.18), lineWidth: isOver ? 1.5 : 1)
        }
        .shadow(color: ringColor.opacity(thresholdStage == .close ? 0.24 : 0.16), radius: thresholdStage == .close ? 22 : 16, x: 0, y: 8)
        .animation(.snappy(duration: 0.35), value: Int(abs(remaining).rounded()))
    }
}

private struct CalorieRing: View {
    let ratio: Double
    let ringColor: Color
    @ScaledMetric(relativeTo: .body) private var lineWidth: CGFloat = 16
    @State private var displayed: Double = 0
    @State private var hasAppeared = false

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color(.systemFill),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))

            Circle()
                .trim(from: 0, to: CGFloat(min(max(displayed, 0), 1.0)))
                .stroke(ringColor, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .onAppear {
            guard !hasAppeared else { return }
            hasAppeared = true
            withAnimation(.smooth(duration: 0.85)) { displayed = ratio }
        }
        .onChange(of: ratio) { _, v in
            guard hasAppeared else { return }
            if abs(v - displayed) >= 0.02 {
                withAnimation(.smooth(duration: 0.55)) { displayed = v }
            } else {
                displayed = v
            }
        }
    }
}

// MARK: - Deficit Equivalent Card

private struct CalorieDeficitEquivalentCard: View {
    let intakeKcal: Double
    let burnKcal: Double

    private var deficitKcal: Double { burnKcal - intakeKcal }
    private var fatEquivalentGrams: Double { max(deficitKcal, 0) / 7700 * 1000 }
    private var isInDeficit: Bool { deficitKcal > 0 }

    private var statusColor: Color {
        isInDeficit ? Color("MilestoneColor") : Color("BurnColor")
    }

    private var valueText: String {
        "\(Int((isInDeficit ? fatEquivalentGrams : abs(deficitKcal)).rounded()))"
    }

    private var unitText: String {
        FitCycleLocalization.string(isInDeficit ? "today.deficit.unit.fatGrams" : "today.unit.kcal")
    }

    private var descriptionText: String {
        if isInDeficit {
            return String(format: FitCycleLocalization.string("today.deficit.description.inDeficit"), Int(deficitKcal.rounded()))
        }
        return String(format: FitCycleLocalization.string("today.deficit.description.over"), Int(abs(deficitKcal).rounded()))
    }

    private var statusHint: LocalizedStringKey {
        if deficitKcal < -500 { return "today.deficit.hint.highOver" }
        if deficitKcal < 0 { return "today.deficit.hint.over" }
        if deficitKcal < 300 { return "today.deficit.hint.nearEven" }
        if deficitKcal < 900 { return "today.deficit.hint.steady" }
        return "today.deficit.hint.highDeficit"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            FitCycleMetricHeader(
                title: "today.deficit.title",
                systemImage: "flame.fill",
                tint: statusColor
            )

            HStack(alignment: .lastTextBaseline, spacing: 4) {
                FitCycleMetricValue(value: valueText, unit: unitText, tint: statusColor)
                Spacer()
            }

            Text(descriptionText)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fitCycleCompactText(lines: 1, minimumScale: 0.78)

            Text(statusHint)
                .font(.caption2)
                .foregroundStyle(statusColor.opacity(0.85))
                .fitCycleCompactText(lines: 2, minimumScale: 0.78)
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, minHeight: 178, maxHeight: 178, alignment: .leading)
        .fitCycleMetricCard(tint: statusColor)
    }
}

// MARK: - Water Progress Card

private struct WaterProgressCard: View {
    let waterMl: Double
    let recommendedMl: Double

    private var ratio: Double {
        recommendedMl > 0 ? waterMl / recommendedMl : 0
    }

    private var progressColor: Color {
        if ratio < 0.4 { return Color("BurnColor") }
        if ratio < 0.8 { return Color("IntakeWarningColor") }
        if ratio <= 1.2 { return Color("BMIColor") }
        return Color("IntakeColor")
    }

    private var statusText: String {
        if ratio < 0.4 { return FitCycleLocalization.string("today.water.status.low") }
        if ratio < 0.8 { return FitCycleLocalization.string("today.water.status.close") }
        if ratio <= 1.2 { return FitCycleLocalization.string("today.water.status.onTrack") }
        return FitCycleLocalization.string("today.water.status.over")
    }

    private var recommendedText: String {
        String(format: FitCycleLocalization.string("today.water.recommended.format"), recommendedMl / 1000)
    }

    private var healthHint: LocalizedStringKey {
        if ratio < 0.4 { return "today.water.hint.low" }
        if ratio < 0.8 { return "today.water.hint.close" }
        if ratio <= 1.2 { return "today.water.hint.onTrack" }
        return "today.water.hint.over"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            FitCycleMetricHeader(
                title: "today.water.title",
                systemImage: "drop.fill",
                tint: progressColor
            )

            HStack(alignment: .lastTextBaseline, spacing: 4) {
                FitCycleMetricValue(
                    value: String(format: "%.1f", waterMl / 1000),
                    unit: FitCycleLocalization.string("today.unit.liter"),
                    tint: progressColor
                )
                Spacer()
                WaterLevelDrop(ratio: ratio, tint: progressColor)
            }

            TodayAnimatedProgressBar(value: ratio, tint: progressColor)

            HStack {
                Text(recommendedText)
                    .fitCycleCompactText(lines: 1, minimumScale: 0.72)
                Spacer()
                Text(statusText)
                    .fitCycleCompactText(lines: 1, minimumScale: 0.72)
            }
            .font(.caption)
            .foregroundStyle(.secondary)

            Text(healthHint)
                .font(.caption2)
                .foregroundStyle(progressColor.opacity(0.85))
                .fitCycleCompactText(lines: 2, minimumScale: 0.78)
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, minHeight: 178, maxHeight: 178, alignment: .leading)
        .fitCycleMetricCard(tint: progressColor)
    }
}

private struct WaterLevelDrop: View {
    let ratio: Double
    let tint: Color

    @State private var displayedRatio: Double = 0

    private var clampedRatio: Double {
        min(max(displayedRatio, 0), 1)
    }

    private var percent: Int {
        Int((min(max(ratio, 0), 1.5) * 100).rounded())
    }

    var body: some View {
        HStack(spacing: 7) {
            ZStack(alignment: .bottom) {
                Image(systemName: "drop.fill")
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundStyle(Color(.systemFill))

                Rectangle()
                    .fill(tint.gradient)
                    .frame(width: 44, height: 44 * clampedRatio)
                    .mask(alignment: .bottom) {
                        Image(systemName: "drop.fill")
                            .font(.system(size: 44, weight: .semibold))
                    }

                Image(systemName: "drop.fill")
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundStyle(tint.opacity(0.10))
            }
            .frame(width: 48, height: 48)

            Text("\(percent)%")
                .font(.title3.weight(.semibold).monospacedDigit())
                .foregroundStyle(tint)
                .contentTransition(.numericText())
                .animation(.snappy(duration: 0.28), value: percent)
        }
        .onAppear {
            withAnimation(.smooth(duration: 0.75)) {
                displayedRatio = ratio
            }
        }
        .onChange(of: ratio) { _, newValue in
            withAnimation(.smooth(duration: 0.48)) {
                displayedRatio = newValue
            }
        }
    }
}

private struct TodayAnimatedProgressBar: View {
    let value: Double
    let tint: Color
    @State private var displayedValue = 0.0

    var body: some View {
        FitCycleProgressBar(value: displayedValue, tint: tint)
            .onAppear {
                withAnimation(.smooth(duration: 0.72)) {
                    displayedValue = value
                }
            }
            .onChange(of: value) { _, newValue in
                withAnimation(.smooth(duration: 0.42)) {
                    displayedValue = newValue
                }
            }
    }
}

// MARK: - Plan Progress Card

private struct PlanProgressCard: View {
    let plan: Plan
    let currentWeightKg: Double?
    let weightUnit: WeightDisplayUnit
    let engine: CalculationEngine

    private var daysPassed: Int {
        max(0, Calendar.current.dateComponents([.day], from: plan.startDate, to: Date()).day ?? 0)
    }

    private var totalDays: Int { plan.duration.days }
    // Day 1 of a 30-day plan → 29 days remaining (not 30)
    private var daysRemaining: Int { max(0, totalDays - daysPassed - 1) }
    private var dayFraction: Double { Double(daysPassed) / Double(totalDays) }

    private var weightLost: Double? {
        guard let cw = currentWeightKg else { return nil }
        return plan.startWeightKg - cw
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            FitCycleMetricHeader(
                title: "today.plan.title",
                systemImage: "calendar",
                tint: Color("IntakeColor")
            )

            if plan.status == .active {
                HStack(alignment: .lastTextBaseline, spacing: 4) {
                    FitCycleMetricValue(
                        value: "\(daysRemaining)",
                        unit: FitCycleLocalization.string("today.unit.day"),
                        tint: Color("IntakeColor")
                    )
                    Spacer()
                    Text(planLabel)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fitCycleCompactText(lines: 1, minimumScale: 0.72)
                }

                HStack {
                    Text(String(format: FitCycleLocalization.string("today.plan.dayProgress.format"), min(daysPassed + 1, totalDays), totalDays))
                        .font(.caption).foregroundStyle(.secondary)
                        .fitCycleCompactText(lines: 1, minimumScale: 0.72)
                    Spacer()
                    if let lost = weightLost {
                        Text(lost > 0.05
                             ? String(format: FitCycleLocalization.string("today.plan.weightLost.format"), weightUnit.formatted(kg: lost))
                            : FitCycleLocalization.string("today.plan.startingPhase"))
                            .font(.caption.weight(.medium))
                            .foregroundStyle(Color("WeightColor"))
                            .fitCycleCompactText(lines: 1, minimumScale: 0.72)
                    }
                }

                TodayAnimatedProgressBar(value: min(dayFraction, 1.0), tint: Color("IntakeColor"))
            } else {
                Text(plan.status == .completed ? FitCycleLocalization.string("today.plan.completed") : FitCycleLocalization.string("today.plan.ended"))
                    .font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, minHeight: 178, maxHeight: 178, alignment: .leading)
        .fitCycleMetricCard(tint: Color("IntakeColor"))
    }

    private var planLabel: String {
        switch plan.duration {
        case .d7:  return FitCycleLocalization.string("today.plan.duration.d7")
        case .d14: return FitCycleLocalization.string("today.plan.duration.d14")
        case .d21: return FitCycleLocalization.string("today.plan.duration.d21")
        case .m1:  return FitCycleLocalization.string("today.plan.duration.m1")
        case .m3:  return FitCycleLocalization.string("today.plan.duration.m3")
        case .m6:  return FitCycleLocalization.string("today.plan.duration.m6")
        case .m12: return FitCycleLocalization.string("today.plan.duration.m12")
        }
    }
}

// MARK: - Weight Trend Card

private struct WeightTrendCard: View {
    let weights: [WeightEntry]
    let plan: Plan?
    let weightUnit: WeightDisplayUnit
    let engine: CalculationEngine

    private var sorted: [WeightEntry] { weights.sorted { $0.date < $1.date } }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            FitCycleMetricHeader(
                title: "today.weight.title",
                systemImage: "scalemass.fill",
                tint: Color("WeightColor")
            )

            if let latest = sorted.last {
                HStack(alignment: .lastTextBaseline, spacing: 4) {
                    FitCycleMetricValue(
                        value: String(format: "%.1f", weightUnit.displayValue(fromKg: latest.weightKg)),
                        unit: weightUnit.symbol,
                        tint: Color("WeightColor")
                    )
                    Spacer()
                }

                if let p = plan, p.status == .active {
                    let progress = engine.calculateProgress(
                        startWeightKg: p.startWeightKg,
                        currentWeightKg: latest.weightKg,
                        targetWeightKg: p.targetWeightKg
                    )
                    let remaining = latest.weightKg - p.targetWeightKg
                    Text(remaining > 0.05
                         ? String(format: FitCycleLocalization.string("today.weight.remaining.format"), weightUnit.formatted(kg: remaining), Int(progress.rounded()))
                        : FitCycleLocalization.string("today.weight.reached"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fitCycleCompactText(lines: 2, minimumScale: 0.78)

                    TodayAnimatedProgressBar(value: progress / 100.0, tint: Color("WeightColor"))
                }
            } else {
                FitCycleInsightEmptyState(
                    systemImage: "scalemass.fill",
                    title: "today.weight.empty.title",
                    message: "today.weight.empty.short",
                    tint: Color("WeightColor")
                )
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, minHeight: 178, maxHeight: 178, alignment: .leading)
        .fitCycleMetricCard(tint: Color("WeightColor"))
    }
}

// MARK: - Sleep Card

private struct SleepCard: View {
    let sleep: SleepSummary

    private var qualityColor: Color {
        if sleep.totalHours < 6 { return Color("BurnColor") }
        if sleep.totalHours <= 9 { return Color("IntakeColor") }
        return .indigo
    }

    private var assessment: String {
        if sleep.totalHours < 6 { return FitCycleLocalization.string("today.sleep.assessment.low") }
        if sleep.totalHours <= 9 { return FitCycleLocalization.string("today.sleep.assessment.recommended") }
        return FitCycleLocalization.string("today.sleep.assessment.long")
    }

    private var readinessText: LocalizedStringKey {
        if sleep.totalHours < 6 { return "today.sleep.readiness.low" }
        if sleep.totalHours <= 9 { return "today.sleep.readiness.recommended" }
        return "today.sleep.readiness.long"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            FitCycleMetricHeader(
                title: "today.sleep.title",
                systemImage: "bed.double.fill",
                tint: .indigo
            )

            HStack(alignment: .lastTextBaseline, spacing: 4) {
                FitCycleMetricValue(
                    value: String(format: "%.1f", sleep.totalHours),
                    unit: FitCycleLocalization.string("today.unit.hour"),
                    tint: qualityColor
                )
                Spacer()
            }

            if let bed = sleep.bedTime, let wake = sleep.wakeTime {
                Text("\(formatTime(bed)) – \(formatTime(wake))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fitCycleCompactText(lines: 1, minimumScale: 0.78)
            }

            Text(assessment)
                .font(.caption)
                .foregroundStyle(qualityColor.opacity(0.85))
                .fitCycleCompactText(lines: 1, minimumScale: 0.78)

            Text(readinessText)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fitCycleCompactText(lines: 2, minimumScale: 0.78)
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, minHeight: 178, maxHeight: 178, alignment: .leading)
        .fitCycleMetricCard(tint: .indigo)
    }

    private func formatTime(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = FitCycleLocalization.preferredLocale
        f.timeStyle = .short
        f.dateStyle = .none
        return f.string(from: date)
    }
}

// MARK: - Quick Log Button

private struct QuickLogButton: View {
    let onFoodTap:     () -> Void
    let onExerciseTap: () -> Void
    let onWeightTap:   () -> Void
    let onWaterTap:    () -> Void

    @State private var showMenu = false
    @State private var actionHapticTrigger = 0

    var body: some View {
        Button { showMenu = true } label: {
            HStack(spacing: 8) {
                Image(systemName: "plus.circle.fill")
                    .font(.title3)
                Text("today.quickLog.title")
                    .font(.subheadline.weight(.semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .padding(.horizontal, FitCycleLayout.compactCardPadding)
            .foregroundStyle(Color.accentColor)
            .fitCycleGlassPanel(cornerRadius: FitCycleLayout.cardRadius)
        }
        .confirmationDialog("today.quickLog.title", isPresented: $showMenu, titleVisibility: .hidden) {
            Button("today.quickLog.food") { performQuickAction(onFoodTap) }
            Button("today.quickLog.water") { performQuickAction(onWaterTap) }
            Button("today.quickLog.exercise") { performQuickAction(onExerciseTap) }
            Button("today.quickLog.weight") { performQuickAction(onWeightTap) }
            Button("common.cancel", role: .cancel) {}
        }
        .fitCyclePressableCard()
        .sensoryFeedback(.impact(weight: .light), trigger: actionHapticTrigger)
    }

    private func performQuickAction(_ action: () -> Void) {
        actionHapticTrigger += 1
        action()
    }
}

// MARK: - Plan Expiry Banner

private struct PlanExpiryBannerView: View {
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                Image(systemName: "clock.badge.exclamationmark.fill")
                    .font(.title3)
                    .foregroundStyle(Color("BurnColor"))
                VStack(alignment: .leading, spacing: 2) {
                    Text("today.planExpired.title")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)
                    Text("today.planExpired.message")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(FitCycleLayout.compactCardPadding)
            .background(Color("BurnColor").opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: FitCycleLayout.cardRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: FitCycleLayout.cardRadius, style: .continuous)
                    .stroke(Color("BurnColor").opacity(0.3), lineWidth: 1)
            )
        }
        .fitCyclePressableCard()
    }
}
