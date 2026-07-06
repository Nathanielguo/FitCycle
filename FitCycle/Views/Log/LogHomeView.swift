import SwiftUI
import SwiftData

struct LogHomeView: View {
    @Query private var profiles: [UserProfile]
    @Query(sort: \WeightEntry.date, order: .reverse) private var weights: [WeightEntry]

    @State private var selectedDate = Date()
    @State private var pickerMeal: MealType = .breakfast
    @State private var showFoodPicker = false
    @State private var showExercisePicker = false
    @State private var showWeightEntry = false
    @State private var showWaterEntry = false

    var body: some View {
        NavigationStack {
            DayLogBodyView(
                selectedDate: $selectedDate,
                onAddFood: { meal in
                    pickerMeal = meal
                    showFoodPicker = true
                },
                onAddExercise: {
                    showExercisePicker = true
                },
                onAddWater: {
                    showWaterEntry = true
                }
            )
            .navigationTitle("tab.log")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Section("log.addFood.section") {
                            Button { openFoodPicker(.breakfast) } label: {
                                Label(MealType.breakfast.displayName, systemImage: MealType.breakfast.icon)
                            }
                            Button { openFoodPicker(.lunch) } label: {
                                Label(MealType.lunch.displayName, systemImage: MealType.lunch.icon)
                            }
                            Button { openFoodPicker(.dinner) } label: {
                                Label(MealType.dinner.displayName, systemImage: MealType.dinner.icon)
                            }
                            Button { openFoodPicker(.snack) } label: {
                                Label(MealType.snack.displayName, systemImage: MealType.snack.icon)
                            }
                        }
                        Section {
                            Button { openExercisePicker() } label: {
                                Label("log.addExercise", systemImage: "figure.run")
                            }
                            Button { openWeightEntry() } label: {
                                Label("today.quickLog.weight", systemImage: "scalemass.fill")
                            }
                            Button { openWaterEntry() } label: {
                                Label("today.quickLog.water", systemImage: "drop.fill")
                            }
                        }
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 17, weight: .semibold))
                    }
                }
            }
            .sheet(isPresented: $showFoodPicker) {
                FoodPickerView(mealType: pickerMeal, date: selectedDate)
                    .presentationCornerRadius(FitCycleLayout.cardRadius)
            }
            .sheet(isPresented: $showExercisePicker) {
                ExercisePickerView(date: selectedDate)
                    .presentationCornerRadius(FitCycleLayout.cardRadius)
            }
            .sheet(isPresented: $showWeightEntry) {
                NavigationStack {
                    RecordWeightView(
                        date: selectedDate,
                        profile: profiles.first,
                        initialWeightKg: weights.first?.weightKg
                    )
                }
                .presentationCornerRadius(FitCycleLayout.cardRadius)
            }
            .sheet(isPresented: $showWaterEntry) {
                NavigationStack {
                    RecordWaterView(date: selectedDate)
                }
                .presentationCornerRadius(FitCycleLayout.cardRadius)
            }
            .onAppear(perform: consumePendingQuickAction)
            .onReceive(NotificationCenter.default.publisher(for: FitCycleWidgetRouteStore.routeDidChangeNotification)) { _ in
                consumePendingQuickAction()
            }
        }
    }

    private func consumePendingQuickAction() {
        switch FitCycleWidgetRouteStore.consumePendingRoute() {
        case .quickLog:
            break
        case .logFood:
            pickerMeal = currentMealType
            showFoodPicker = true
        case .logWater:
            showWaterEntry = true
        case .logWeight:
            showWeightEntry = true
        case nil:
            break
        }
    }

    private func openFoodPicker(_ meal: MealType) {
        pickerMeal = meal
        showFoodPicker = true
    }

    private func openExercisePicker() {
        showExercisePicker = true
    }

    private func openWeightEntry() {
        showWeightEntry = true
    }

    private func openWaterEntry() {
        showWaterEntry = true
    }

    private var currentMealType: MealType {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 6..<10:  return .breakfast
        case 11..<14: return .lunch
        case 17..<21: return .dinner
        default:      return .snack
        }
    }
}

// MARK: - Date Navigator

private struct DateNavigatorBar: View {
    @Binding var selectedDate: Date

    private var isToday: Bool {
        Calendar.current.isDateInToday(selectedDate)
    }

    var body: some View {
        HStack(spacing: 0) {
            Button {
                step(by: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)

            Spacer()

            Text(dateLabel)
                .font(.subheadline.weight(.semibold))

            Spacer()

            Button {
                step(by: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 16, weight: .semibold))
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .disabled(isToday)
            .opacity(isToday ? 0.3 : 1)
        }
        .padding(.horizontal, 8)
    }

    private var dateLabel: String {
        let cal = Calendar.current
        if cal.isDateInToday(selectedDate) { return FitCycleLocalization.string("date.today") }
        if cal.isDateInYesterday(selectedDate) { return FitCycleLocalization.string("date.yesterday") }
        return selectedDate.formatted(.dateTime.month(.abbreviated).day().locale(FitCycleLocalization.preferredLocale))
    }

    private func step(by days: Int) {
        guard let next = Calendar.current.date(byAdding: .day, value: days, to: selectedDate) else { return }
        if days > 0 && next > Date() { return }
        selectedDate = next
    }
}

// MARK: - Day Log Body (owns @Query for both food and exercise)

private struct DayLogBodyView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(HealthDataSnapshot.self) private var healthSnapshot
    @Environment(MilestoneService.self) private var milestoneService
    @Query private var foodEntries: [FoodEntry]
    @Query private var exerciseEntries: [ExerciseEntry]
    @Query private var waterEntries: [WaterEntry]
    @Query private var profiles: [UserProfile]
    @Query(sort: \WeightEntry.date, order: .reverse) private var allWeightEntries: [WeightEntry]

    @Binding var selectedDate: Date
    @State private var editingFoodEntry: FoodEntry?
    let onAddFood: (MealType) -> Void
    let onAddExercise: () -> Void
    let onAddWater: () -> Void

    private var date: Date { selectedDate }

    init(
        selectedDate: Binding<Date>,
        onAddFood: @escaping (MealType) -> Void,
        onAddExercise: @escaping () -> Void,
        onAddWater: @escaping () -> Void
    ) {
        self._selectedDate = selectedDate
        self.onAddFood = onAddFood
        self.onAddExercise = onAddExercise
        self.onAddWater = onAddWater
        let d = selectedDate.wrappedValue
        let cal = Calendar.current
        let start = cal.startOfDay(for: d)
        let end = cal.date(byAdding: .day, value: 1, to: start)!
        _foodEntries = Query(
            filter: #Predicate<FoodEntry> { entry in
                entry.date >= start && entry.date < end
            },
            sort: \FoodEntry.date
        )
        _exerciseEntries = Query(
            filter: #Predicate<ExerciseEntry> { entry in
                entry.date >= start && entry.date < end
            },
            sort: \ExerciseEntry.date
        )
        _waterEntries = Query(
            filter: #Predicate<WaterEntry> { entry in
                entry.date >= start && entry.date < end
            },
            sort: \WaterEntry.date
        )
    }

    private var totalIntakeKcal: Double { foodEntries.reduce(0) { $0 + $1.kcal } }

    // Display burn: today's real-time HealthKit active+resting total when available.
    // Matches Today's ring denominator so both tabs stay in sync.
    private var totalBurnKcal: Double {
        guard let p = profiles.first else { return exerciseEntries.reduce(0) { $0 + $1.kcal } }
        let currentWt = allWeightEntries.first?.weightKg ?? 65.0
        return healthSnapshot.displayTotalBurn(for: date, profile: p, currentWeightKg: currentWt)
    }

    private var overlappingManualExerciseIds: Set<UUID> {
        let healthKitEntries = exerciseEntries.filter { $0.source == .healthKit }
        guard !healthKitEntries.isEmpty else { return [] }

        return Set(exerciseEntries.compactMap { entry in
            guard entry.source == .manual else { return nil }
            return healthKitEntries.contains { intervalsOverlap(entry, $0) } ? entry.id : nil
        })
    }

    var body: some View {
        List {
            // Date navigator — inline at top, scrolls with content
            Section {
                DateNavigatorBar(selectedDate: $selectedDate)
                    .listRowInsets(EdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 8))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }

            // Summary card — always visible
            Section {
                SummaryCardView(
                    intakeKcal: totalIntakeKcal,
                    burnKcal: totalBurnKcal,
                    mealCount: Set(foodEntries.map(\.mealType)).count,
                    exerciseMinutes: Int(exerciseEntries.reduce(0) { $0 + $1.durationMinutes }),
                    waterMl: waterEntries.reduce(0) { $0 + $1.milliliters }
                )
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }

            // Food sections by meal
            ForEach(MealType.allCases, id: \.self) { meal in
                MealSection(
                    meal: meal,
                    entries: foodEntries.filter { $0.mealType == meal },
                    onDelete: { modelContext.delete($0) },
                    onEdit: { editingFoodEntry = $0 },
                    onAdd: { onAddFood(meal) }
                )
            }

            // Exercise section
            ExerciseSection(
                entries: exerciseEntries,
                overlappingManualEntryIds: overlappingManualExerciseIds,
                onDelete: { modelContext.delete($0) },
                onAdd: onAddExercise
            )

            WaterSection(
                entries: waterEntries,
                onDelete: { modelContext.delete($0) },
                onAdd: onAddWater
            )
        }
        .listStyle(.insetGrouped)
        .scrollIndicators(.hidden)
        .task(id: date) {
            await syncHealthKitWorkouts()

            guard Calendar.current.isDateInToday(date) else { return }
            while !Task.isCancelled {
                await healthSnapshot.refresh()
                try? await Task.sleep(for: HealthDataSnapshot.liveRefreshIntervalSeconds)
            }
        }
        .sheet(item: $editingFoodEntry) { entry in
            EditFoodEntryView(entry: entry)
        }
    }

    private func syncHealthKitWorkouts() async {
        guard HealthKitService.shared.isHealthDataAvailable() else { return }
        let cal = Calendar.current
        let start = cal.startOfDay(for: date)
        let end   = cal.date(byAdding: .day, value: 1, to: start)!

        let workouts = await HealthKitService.shared.fetchWorkouts(from: start, to: end)
        let existingUUIDs = Set(exerciseEntries.compactMap { $0.healthKitUUID })

        var insertedAny = false
        for workout in workouts where !existingUUIDs.contains(workout.uuid) {
            let entry = ExerciseEntry(
                date: workout.startDate,
                exerciseId: nil,
                exerciseNameZh: workout.workoutType,
                durationMinutes: workout.durationMinutes,
                kcal: workout.kcal,
                source: .healthKit,
                healthKitUUID: workout.uuid
            )
            modelContext.insert(entry)
            insertedAny = true
        }
        if insertedAny {
            milestoneService.check(context: modelContext)
        }
    }

    private func intervalsOverlap(_ lhs: ExerciseEntry, _ rhs: ExerciseEntry) -> Bool {
        let lhsEnd = lhs.date.addingTimeInterval(max(0, lhs.durationMinutes) * 60)
        let rhsEnd = rhs.date.addingTimeInterval(max(0, rhs.durationMinutes) * 60)
        return max(lhs.date, rhs.date) < min(lhsEnd, rhsEnd)
    }
}

// MARK: - Summary Card

private struct SummaryCardView: View {
    let intakeKcal: Double
    let burnKcal: Double
    let mealCount: Int
    let exerciseMinutes: Int
    let waterMl: Double

    private var netDeficit: Double { burnKcal - intakeKcal }
    private var intakeProgress: Double {
        guard burnKcal > 0 else { return 0 }
        return min(max(intakeKcal / burnKcal, 0), 1.2)
    }
    private var remainingTitle: String {
        FitCycleLocalization.string(netDeficit >= 0 ? "log.summary.remaining" : "log.summary.over")
    }
    private var remainingValue: Double { abs(netDeficit) }
    private var statusColor: Color { netDeficit >= 0 ? Color("IntakeColor") : Color("BurnColor") }
    private var intakeText: String {
        String(format: FitCycleLocalization.string("log.summary.intake.format"), Int(intakeKcal.rounded()))
    }
    private var burnText: String {
        String(format: FitCycleLocalization.string("log.summary.burn.format"), Int(burnKcal.rounded()))
    }
    private var mealValue: String {
        String(format: FitCycleLocalization.string("log.summary.meals.format"), mealCount)
    }
    private var exerciseValue: String {
        exerciseMinutes > 0
        ? String(format: FitCycleLocalization.string("log.summary.exerciseMinutes.format"), exerciseMinutes)
        : FitCycleLocalization.string("log.summary.notLogged")
    }
    private var waterValue: String {
        waterMl > 0
        ? String(format: FitCycleLocalization.string("log.summary.waterMl.format"), Int(waterMl.rounded()))
        : FitCycleLocalization.string("log.summary.notLogged")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                SummaryStatusHeader(tint: statusColor)
                Spacer()
                Text(remainingTitle)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(statusColor)
            }

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                FitCycleMetricValue(
                    value: "\(Int(remainingValue))",
                    unit: FitCycleLocalization.string("today.unit.kcal"),
                    tint: statusColor
                )
                Spacer(minLength: 12)
                VStack(alignment: .trailing, spacing: 4) {
                    Text(intakeText)
                        .foregroundStyle(Color("IntakeColor"))
                        .contentTransition(.numericText())
                        .animation(.snappy(duration: 0.28), value: intakeText)
                    Text(burnText)
                        .foregroundStyle(Color("BurnColor"))
                        .contentTransition(.numericText())
                        .animation(.snappy(duration: 0.28), value: burnText)
                }
                .font(.caption.weight(.medium))
                .monospacedDigit()
            }

            VStack(alignment: .leading, spacing: 8) {
                FitCycleProgressBar(value: intakeProgress, tint: statusColor)
                HStack {
                    Text("log.summary.progressLabel")
                    Spacer()
                    Text("\(Int(min(intakeProgress, 1) * 100))%")
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .animation(.snappy(duration: 0.28), value: Int(min(intakeProgress, 1) * 100))
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            HStack(spacing: 8) {
                RecordPill(systemImage: "fork.knife", title: FitCycleLocalization.string("log.summary.food"), value: mealValue, tint: Color("IntakeColor"))
                RecordPill(systemImage: "figure.run", title: FitCycleLocalization.string("log.summary.exercise"), value: exerciseValue, tint: Color("BurnColor"))
                RecordPill(systemImage: "drop.fill", title: FitCycleLocalization.string("log.summary.water"), value: waterValue, tint: Color("BMIColor"))
            }
        }
        .padding(FitCycleLayout.emphasizedCardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: FitCycleLayout.emphasizedCardRadius, style: .continuous)
                .fill(.regularMaterial)
                .overlay(alignment: .topTrailing) {
                    Circle()
                        .fill(statusColor.opacity(0.18))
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
                .stroke(statusColor.opacity(0.18), lineWidth: 1)
        }
        .shadow(color: statusColor.opacity(0.16), radius: 18, x: 0, y: 8)
    }
}

private struct SummaryStatusHeader: View {
    let tint: Color
    @State private var animate = false

    var body: some View {
        HStack(spacing: 9) {
            ZStack {
                TimelineView(.animation(minimumInterval: 1.8)) { timeline in
                    let phase = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3.6) / 3.6
                    Circle()
                        .stroke(tint.opacity(0.20), lineWidth: 4)
                        .scaleEffect(animate ? 1 + phase * 0.22 : 0.86)
                        .opacity(animate ? 0.72 - phase * 0.52 : 0)
                }

                Image(systemName: "checklist")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(tint)
                    .frame(width: 28, height: 28)
                    .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            }
            .frame(width: 34, height: 34)

            Text("log.summary.title")
                .font(.title3.weight(.semibold))
                .fitCycleCompactText(lines: 1, minimumScale: 0.82)
        }
        .onAppear {
            animate = true
        }
    }
}

private struct RecordPill: View {
    let systemImage: String
    let title: String
    let value: String
    let tint: Color

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: systemImage)
                .font(.caption.weight(.semibold))
                .foregroundStyle(tint)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fitCycleCompactText(lines: 1, minimumScale: 0.68)
                Text(value)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                    .fitCycleCompactText(lines: 1, minimumScale: 0.62)
            }
            .layoutPriority(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, FitCycleLayout.pillHorizontalPadding)
        .padding(.vertical, FitCycleLayout.pillVerticalPadding)
        .background {
            RoundedRectangle(cornerRadius: FitCycleLayout.insetPanelRadius, style: .continuous)
                .fill(Color(.tertiarySystemGroupedBackground))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String(format: FitCycleLocalization.string("accessibility.titleValue.format"), title, value))
    }
}

// MARK: - Meal Section

private struct MealSection: View {
    let meal: MealType
    let entries: [FoodEntry]
    let onDelete: (FoodEntry) -> Void
    let onEdit: (FoodEntry) -> Void
    let onAdd: () -> Void

    var body: some View {
        Section {
            if entries.isEmpty {
                Button(action: onAdd) {
                    LogEmptyActionRow(
                        title: "log.food.empty.title",
                        message: emptyMessage,
                        tint: Color("IntakeColor")
                    )
                }
                .buttonStyle(.plain)
            } else {
                ForEach(entries) { entry in
                    Button { onEdit(entry) } label: {
                        FoodEntryRow(entry: entry)
                    }
                    .buttonStyle(.plain)
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            onDelete(entry)
                        } label: {
                            Label("common.delete", systemImage: "trash")
                        }
                    }
                }
            }
        } header: {
            Label(meal.displayName, systemImage: meal.icon)
                .font(.footnote.weight(.semibold))
                .textCase(nil)
        }
    }

    private var emptyMessage: LocalizedStringKey {
        switch meal {
        case .breakfast:
            return "log.food.empty.breakfast.message"
        case .lunch:
            return "log.food.empty.lunch.message"
        case .dinner:
            return "log.food.empty.dinner.message"
        case .snack:
            return "log.food.empty.snack.message"
        }
    }
}

// MARK: - Exercise Section

private struct ExerciseSection: View {
    let entries: [ExerciseEntry]
    let overlappingManualEntryIds: Set<UUID>
    let onDelete: (ExerciseEntry) -> Void
    let onAdd: () -> Void

    @State private var showHealthKitAlert = false

    var body: some View {
        Section {
            if entries.isEmpty {
                Button(action: onAdd) {
                    LogEmptyActionRow(
                        title: "log.exercise.empty.title",
                        message: "log.exercise.empty.message",
                        tint: Color("BurnColor")
                    )
                }
                .buttonStyle(.plain)
            } else {
                ForEach(entries) { entry in
                    ExerciseEntryRow(
                        entry: entry,
                        showOverlapWarning: overlappingManualEntryIds.contains(entry.id)
                    )
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        if entry.source == .healthKit {
                            Button {
                                showHealthKitAlert = true
                            } label: {
                                Label("log.exercise.source", systemImage: "heart.fill")
                            }
                            .tint(.pink)
                        } else {
                            Button(role: .destructive) {
                                onDelete(entry)
                            } label: {
                                Label("common.delete", systemImage: "trash")
                            }
                        }
                    }
                }
            }
        } header: {
            Label("log.summary.exercise", systemImage: "figure.run")
                .font(.footnote.weight(.semibold))
                .textCase(nil)
        }
        .alert("log.exercise.healthKitAlert.title", isPresented: $showHealthKitAlert) {
            Button("common.ok", role: .cancel) {}
        } message: {
            Text("log.exercise.healthKitAlert.message")
        }
    }
}

// MARK: - Water Section

private struct WaterSection: View {
    let entries: [WaterEntry]
    let onDelete: (WaterEntry) -> Void
    let onAdd: () -> Void

    private var totalMl: Double {
        entries.reduce(0) { $0 + $1.milliliters }
    }

    var body: some View {
        Section {
            if entries.isEmpty {
                Button(action: onAdd) {
                    LogEmptyActionRow(
                        title: "log.water.empty.title",
                        message: "log.water.empty.message",
                        tint: Color("BMIColor")
                    )
                }
                .buttonStyle(.plain)
            } else {
                HStack {
                    Text("log.water.todayTotal")
                    Spacer()
                    Text(String(format: FitCycleLocalization.string("log.water.totalLiter.format"), totalMl / 1000))
                        .font(.body.monospacedDigit().weight(.semibold))
                        .foregroundStyle(Color("BMIColor"))
                }

                ForEach(entries) { entry in
                    WaterEntryRow(entry: entry)
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                onDelete(entry)
                            } label: {
                                Label("common.delete", systemImage: "trash")
                            }
                        }
                }
            }
        } header: {
            Label("log.summary.water", systemImage: "drop.fill")
                .font(.footnote.weight(.semibold))
                .textCase(nil)
        }
    }
}

private struct LogEmptyActionRow: View {
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    let tint: Color

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.88)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 12)

            Text("common.add")
                .font(.caption.weight(.semibold))
                .foregroundStyle(tint)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(tint.opacity(0.12), in: Capsule())
        }
        .frame(maxWidth: .infinity, minHeight: 56, maxHeight: 56, alignment: .center)
        .contentShape(Rectangle())
    }
}

// MARK: - Row Views

private struct FoodEntryRow: View {
    let entry: FoodEntry

    private var quantityLabel: String {
        let q = entry.quantity
        let formatted = q == q.rounded() ? "\(Int(q))" : String(format: "%.1f", q)
        // Quantity 1 shows the unit as-is; larger quantities show a multiplier.
        return q == 1.0 ? entry.displayUnitLabel : "\(formatted) × \(entry.displayUnitLabel)"
    }

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.displayName)
                    .font(.body)
                Text(quantityLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("\(Int(entry.kcal))")
                    .font(.callout.weight(.semibold).monospacedDigit())
                    .foregroundStyle(Color("IntakeColor"))
                Text("today.unit.kcal")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct WaterEntryRow: View {
    let entry: WaterEntry

    var body: some View {
        HStack {
            Image(systemName: "drop.fill")
                .font(.title3)
                .foregroundStyle(Color("BMIColor"))
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(displayNote)
                    .font(.body)
                Text(formatTime(entry.date))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text("\(Int(entry.milliliters)) ml")
                .font(.callout.weight(.semibold).monospacedDigit())
                .foregroundStyle(Color("BMIColor"))
        }
    }

    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = FitCycleLocalization.preferredLocale
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter.string(from: date)
    }

    private var displayNote: String {
        if FitCycleLocalization.prefersEnglish {
            if entry.note == "饮水" { return FitCycleLocalization.string("饮水") }
            if let displayName = FoodDatabaseService.shared.displayName(matchingChineseName: entry.note) {
                return displayName
            }
        }
        return entry.note
    }
}

private struct ExerciseEntryRow: View {
    let entry: ExerciseEntry
    var showOverlapWarning: Bool = false

    private var symbol: String {
        if entry.source == .healthKit { return "heart.fill" }
        guard let id = entry.exerciseId else { return "figure.run" }
        return ExerciseDatabaseService.shared.exerciseItem(byId: id)?.symbol ?? "figure.run"
    }

    private var iconColor: Color { entry.source == .healthKit ? .pink : .orange }
    private var durationLabel: String {
        String(format: FitCycleLocalization.string("log.exercise.durationMinutes.format"), Int(entry.durationMinutes))
    }

    var body: some View {
        HStack {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(iconColor)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(entry.displayName)
                        .font(.body)
                    if showOverlapWarning {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(.yellow)
                    }
                }
                Text(durationLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("\(Int(entry.kcal))")
                    .font(.callout.weight(.semibold).monospacedDigit())
                    .foregroundStyle(Color("BurnColor"))
                Text("today.unit.kcal")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Edit Food Entry

struct EditFoodEntryView: View {
    @Environment(\.dismiss) private var dismiss
    let entry: FoodEntry

    @State private var quantity: Double
    @State private var mealType: MealType
    @State private var hapticTrigger = false

    private let perUnitKcal: Double
    private let perUnitProtein: Double
    private let perUnitCarbs: Double
    private let perUnitFat: Double

    init(entry: FoodEntry) {
        self.entry = entry
        _quantity = State(initialValue: entry.quantity)
        _mealType = State(initialValue: entry.mealType)
        let q = max(0.5, entry.quantity)
        perUnitKcal    = entry.kcal    / q
        perUnitProtein = entry.protein / q
        perUnitCarbs   = entry.carbs   / q
        perUnitFat     = entry.fat     / q
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: FitCycleLayout.cardVerticalSpacing) {
                    headerCard
                    quantityCard
                    detailCard
                }
                .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
                .padding(.top, FitCycleLayout.pageVerticalPadding)
                .padding(.bottom, 96)
            }
            .scrollIndicators(.hidden)
            .background(Color(.systemGroupedBackground))
            .navigationTitle(FitCycleLocalization.string("编辑记录"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(FitCycleLocalization.string("取消")) { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    save()
                } label: {
                    Text(FitCycleLocalization.string("保存记录"))
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(Color("IntakeColor"), in: RoundedRectangle(cornerRadius: FitCycleLayout.insetPanelRadius, style: .continuous))
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
                .padding(.top, 10)
                .padding(.bottom, 8)
                .background(.regularMaterial)
            }
        }
        .presentationCornerRadius(FitCycleLayout.cardRadius)
        .sensoryFeedback(.success, trigger: hapticTrigger)
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                Image(systemName: "fork.knife.circle.fill")
                    .font(.title2)
                    .foregroundStyle(Color("IntakeColor"))
                    .frame(width: 44, height: 44)
                    .background(Color("IntakeColor").opacity(0.12), in: RoundedRectangle(cornerRadius: FitCycleLayout.insetPanelRadius, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text(entry.displayName)
                        .font(.headline)
                    Text(entry.displayUnitLabel)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            HStack(alignment: .lastTextBaseline, spacing: 8) {
                Text("\(Int(totalKcal))")
                    .font(.system(size: 58, weight: .bold, design: .rounded))
                    .foregroundStyle(Color("IntakeColor"))
                    .monospacedDigit()
                Text(FitCycleLocalization.string("千卡"))
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(Color("IntakeColor").opacity(0.75))
                    .padding(.bottom, 8)
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

    private var quantityCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            Label(FitCycleLocalization.string("份量"), systemImage: "scalemass.fill")
                .font(.headline)

            HStack(alignment: .lastTextBaseline, spacing: 8) {
                Text(quantityText)
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .foregroundStyle(Color("IntakeColor"))
                    .monospacedDigit()
                Text(FitCycleLocalization.string("份"))
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color("IntakeColor").opacity(0.75))
                    .padding(.bottom, 6)
            }

            Slider(value: $quantity, in: 0.5...10, step: 0.5)
                .tint(Color("IntakeColor"))

            HStack(spacing: 12) {
                quantityStepButton(systemName: "minus", delta: -0.5)
                Stepper(FitCycleLocalization.string("微调"), value: $quantity, in: 0.5...10, step: 0.5)
                    .labelsHidden()
                quantityStepButton(systemName: "plus", delta: 0.5)
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

    private var detailCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label(FitCycleLocalization.string("营养与餐次"), systemImage: "list.bullet.rectangle")
                .font(.headline)

            Picker(FitCycleLocalization.string("餐次"), selection: $mealType) {
                ForEach(MealType.allCases, id: \.self) { meal in
                    Label(meal.displayName, systemImage: meal.icon).tag(meal)
                }
            }
            .pickerStyle(.segmented)

            Divider()

            editNutrientRow(FitCycleLocalization.string("热量"), value: totalKcal, unit: FitCycleLocalization.string("千卡"), color: Color("IntakeColor"))
            editNutrientRow(FitCycleLocalization.string("蛋白质"), value: totalProtein, unit: "g", color: .blue)
            editNutrientRow(FitCycleLocalization.string("碳水化合物"), value: totalCarbs, unit: "g", color: .orange)
            editNutrientRow(FitCycleLocalization.string("脂肪"), value: totalFat, unit: "g", color: .pink)
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

    private var totalKcal: Double { perUnitKcal * quantity }
    private var totalProtein: Double { perUnitProtein * quantity }
    private var totalCarbs: Double { perUnitCarbs * quantity }
    private var totalFat: Double { perUnitFat * quantity }

    private var quantityText: String {
        quantity == quantity.rounded() ? "\(Int(quantity))" : String(format: "%.1f", quantity)
    }

    private func quantityStepButton(systemName: String, delta: Double) -> some View {
        Button {
            quantity = min(max(quantity + delta, 0.5), 10)
        } label: {
            Image(systemName: systemName)
                .font(.system(size: 16, weight: .semibold))
                .frame(width: 44, height: 36)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func editNutrientRow(_ label: String, value: Double, unit: String, color: Color) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(.primary)
            Spacer()
            Text(value == value.rounded()
                 ? "\(Int(value)) \(unit)"
                 : String(format: "%.1f \(unit)", value))
                .font(.body.monospacedDigit().weight(.semibold))
                .foregroundStyle(color)
        }
    }

    private func save() {
        entry.quantity = quantity
        entry.mealType = mealType
        entry.kcal     = perUnitKcal    * quantity
        entry.protein  = perUnitProtein * quantity
        entry.carbs    = perUnitCarbs   * quantity
        entry.fat      = perUnitFat     * quantity
        hapticTrigger.toggle()
        dismiss()
    }
}
