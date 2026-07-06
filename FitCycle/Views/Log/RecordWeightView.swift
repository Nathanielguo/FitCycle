import SwiftUI
import SwiftData

struct RecordWeightView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(MilestoneService.self) private var milestoneService

    @Query(sort: \WeightEntry.date, order: .reverse) private var weights: [WeightEntry]

    let profile: UserProfile?

    @State private var date: Date
    @State private var unit: WeightDisplayUnit
    @State private var displayWeight: Double
    @State private var showRangeError = false

    private let engine = CalculationEngine()

    init(date: Date = Date(), profile: UserProfile?, initialWeightKg: Double? = nil) {
        self.profile = profile
        let initialUnit = profile?.preferredWeightUnit ?? .kilogram
        _date = State(initialValue: date)
        _unit = State(initialValue: initialUnit)
        _displayWeight = State(initialValue: initialUnit.displayValue(fromKg: initialWeightKg ?? 70))
    }

    private var latestWeight: WeightEntry? {
        weights.first
    }

    private var weightKg: Double {
        unit.kgValue(fromDisplayValue: displayWeight)
    }

    private var bmi: Double? {
        guard let profile else { return nil }
        return engine.calculateBMI(weightKg: weightKg, heightCm: profile.heightCm)
    }

    private var deltaFromLatest: Double? {
        guard let latestWeight else { return nil }
        return weightKg - latestWeight.weightKg
    }

    var body: some View {
        ScrollView {
            VStack(spacing: FitCycleLayout.cardVerticalSpacing) {
                headerCard
                detailCard
            }
            .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
            .padding(.top, FitCycleLayout.pageVerticalPadding)
            .padding(.bottom, 96)
        }
        .scrollIndicators(.hidden)
        .background(Color(.systemGroupedBackground))
        .navigationTitle(FitCycleLocalization.string("记录体重"))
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
                Text(FitCycleLocalization.string("保存体重"))
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(Color("WeightColor"), in: RoundedRectangle(cornerRadius: FitCycleLayout.insetPanelRadius, style: .continuous))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .background(.regularMaterial)
        }
        .onAppear {
            if displayWeight == unit.displayValue(fromKg: 70), let latestWeight {
                displayWeight = unit.displayValue(fromKg: latestWeight.weightKg)
            }
        }
        .alert(FitCycleLocalization.string("体重范围错误"), isPresented: $showRangeError) {
            Button(FitCycleLocalization.string("好"), role: .cancel) {}
        } message: {
            Text(FitCycleLocalization.string("请输入 20–300 kg（40–600 斤）之间的有效体重。"))
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Label(FitCycleLocalization.string("当前体重"), systemImage: "scalemass.fill")
                    .font(.headline)
                    .foregroundStyle(Color("WeightColor"))
                Spacer()
                Picker(FitCycleLocalization.string("体重单位"), selection: unitBinding) {
                    ForEach(WeightDisplayUnit.allCases, id: \.self) { unit in
                        Text(unit.title).tag(unit)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 132)
            }

            HStack(alignment: .lastTextBaseline, spacing: 8) {
                TextField("70.0", value: $displayWeight, format: .number.precision(.fractionLength(1)))
                    .keyboardType(.decimalPad)
                    .font(.system(size: 58, weight: .bold, design: .rounded))
                    .foregroundStyle(Color("WeightColor"))
                    .multilineTextAlignment(.leading)
                    .monospacedDigit()
                Text(unit.symbol)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(Color("WeightColor").opacity(0.75))
                    .padding(.bottom, 8)
            }

            HStack(spacing: 12) {
                weightStepButton(systemName: "minus", delta: -unit.step)
                Stepper(FitCycleLocalization.string("微调"), value: $displayWeight, in: unit.range, step: unit.step)
                    .labelsHidden()
                weightStepButton(systemName: "plus", delta: unit.step)
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

    private var detailCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label(FitCycleLocalization.string("记录详情"), systemImage: "calendar")
                .font(.headline)

            DatePicker(FitCycleLocalization.string("日期"), selection: $date, in: ...Date(), displayedComponents: [.date])

            Divider()

            metricRow(
                title: FitCycleLocalization.string("换算"),
                value: String(format: FitCycleLocalization.string("%.1f kg · %.1f 斤"), weightKg, weightKg * 2),
                color: .secondary
            )

            if let bmi {
                metricRow(
                    title: "BMI",
                    value: String(format: "%.1f", bmi),
                    color: Color("BMIColor")
                )
            }

            if let delta = deltaFromLatest {
                metricRow(
                    title: FitCycleLocalization.string("较上次"),
                    value: deltaText(delta),
                    color: delta <= 0 ? Color("WeightColor") : Color("BurnColor")
                )
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

    private var unitBinding: Binding<WeightDisplayUnit> {
        Binding(
            get: { unit },
            set: { newUnit in
                let kg = weightKg
                unit = newUnit
                displayWeight = newUnit.displayValue(fromKg: kg)
                profile?.preferredWeightUnit = newUnit
            }
        )
    }

    private func weightStepButton(systemName: String, delta: Double) -> some View {
        Button {
            displayWeight = min(max(displayWeight + delta, unit.range.lowerBound), unit.range.upperBound)
        } label: {
            Image(systemName: systemName)
                .font(.system(size: 16, weight: .semibold))
                .frame(width: 44, height: 36)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func metricRow(title: String, value: String, color: Color) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.body.weight(.semibold).monospacedDigit())
                .foregroundStyle(color)
        }
    }

    private func deltaText(_ delta: Double) -> String {
        let absDelta = abs(delta)
        if absDelta < 0.05 { return FitCycleLocalization.string("基本持平") }
        return delta > 0
            ? String(format: "+%.1f kg", absDelta)
            : String(format: "-%.1f kg", absDelta)
    }

    private func save() {
        guard weightKg >= 20, weightKg <= 300 else {
            showRangeError = true
            return
        }

        let entry = WeightEntry(date: date, weightKg: weightKg, source: .manual)
        modelContext.insert(entry)
        profile?.preferredWeightUnit = unit
        milestoneService.check(context: modelContext)
        Task { try? await HealthKitService.shared.writeWeight(weightKg, date: date) }
        dismiss()
    }
}
