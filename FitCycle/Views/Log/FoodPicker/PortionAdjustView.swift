import SwiftUI
import SwiftData

struct PortionAdjustView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(MilestoneService.self) private var milestoneService

    let source: FoodSource
    @State var mealType: MealType
    let date: Date
    let onAdded: (() -> Void)?
    let syncsWater: Bool?

    @State private var quantity: Double = 1.0
    @State private var hapticTrigger = false

    init(source: FoodSource, mealType: MealType, date: Date, syncsWater: Bool? = nil, onAdded: (() -> Void)? = nil) {
        self.source = source
        _mealType = State(initialValue: mealType)
        self.date = date
        self.syncsWater = syncsWater
        self.onAdded = onAdded
    }

    private var totalKcal: Double   { source.kcalPerUnit * quantity }
    private var totalProtein: Double { source.protein * quantity }
    private var totalCarbs: Double   { source.carbs * quantity }
    private var totalFat: Double     { source.fat * quantity }

    var body: some View {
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
        .navigationTitle(FitCycleLocalization.string("调整份量"))
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            Button {
                addEntry()
            } label: {
                Text(FitCycleLocalization.string("添加食物"))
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
                    Text(source.displayName)
                        .font(.headline)
                    Text(source.displayUnitLabel)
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

            NutrientRow(label: FitCycleLocalization.string("热量"), value: totalKcal, unit: FitCycleLocalization.string("千卡"), color: Color("IntakeColor"))
            NutrientRow(label: FitCycleLocalization.string("蛋白质"), value: totalProtein, unit: "g", color: .blue)
            NutrientRow(label: FitCycleLocalization.string("碳水化合物"), value: totalCarbs, unit: "g", color: .orange)
            NutrientRow(label: FitCycleLocalization.string("脂肪"), value: totalFat, unit: "g", color: .pink)
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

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

    private func addEntry() {
        let entry = FoodEntry(
            date: date,
            mealType: mealType,
            foodNameZh: source.nameZh,
            foodNameEn: source.nameEn,
            quantity: quantity,
            unitLabel: source.unitLabel,
            kcal: totalKcal,
            protein: totalProtein,
            carbs: totalCarbs,
            fat: totalFat,
            source: source.entrySource,
            sourceFoodId: source.sourceFoodId
        )
        modelContext.insert(entry)

        Task {
            try? await HealthKitService.shared.writeFoodNutrition(
                kcal: totalKcal,
                protein: totalProtein,
                carbs: totalCarbs,
                fat: totalFat,
                date: date
            )
        }

        if let waterMl = source.waterMilliliters(quantity: quantity, syncsWater: syncsWater) {
            let waterEntry = WaterEntry(
                date: date,
                milliliters: waterMl,
                note: source.displayName,
                source: source.entrySource
            )
            modelContext.insert(waterEntry)

            Task {
                try? await HealthKitService.shared.writeWater(waterMl / 1000, date: date)
            }
        }

        milestoneService.check(context: modelContext)
        hapticTrigger.toggle()
        onAdded?()
        dismiss()
    }
}

private struct NutrientRow: View {
    let label: String
    let value: Double
    let unit: String
    let color: Color

    var body: some View {
        HStack {
            Text(label)
                .foregroundStyle(.primary)
            Spacer()
            Text(value == value.rounded() ? "\(Int(value)) \(unit)" : String(format: "%.1f \(unit)", value))
                .font(.body.monospacedDigit().weight(.semibold))
                .foregroundStyle(color)
        }
    }
}
