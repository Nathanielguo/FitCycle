import SwiftUI
import SwiftData

struct AddCustomFoodView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let mealType: MealType
    let date: Date
    let prefilledName: String
    let defaultUnitLabel: String
    let syncsWater: Bool

    @State private var nameZh: String
    @State private var nameEn = ""
    @State private var selectedCategory = "staple"
    @State private var unitLabel: String
    @State private var kcalText = ""
    @State private var proteinText = ""
    @State private var carbsText = ""
    @State private var fatText = ""

    @State private var showPortionAdjust = false
    @State private var savedFood: CustomFood?

    private var categories: [(key: String, label: String)] {
        FoodDatabaseService.shared.categories() + [("other", FitCycleLocalization.string("自定义"))]
    }

    private var isValid: Bool {
        !nameZh.trimmingCharacters(in: .whitespaces).isEmpty && !kcalText.isEmpty && Double(kcalText) != nil
    }

    init(
        mealType: MealType,
        date: Date,
        prefilledName: String = "",
        defaultUnitLabel: String = FitCycleLocalization.string("1份"),
        syncsWater: Bool = false
    ) {
        self.mealType = mealType
        self.date = date
        self.prefilledName = prefilledName
        self.defaultUnitLabel = defaultUnitLabel
        self.syncsWater = syncsWater
        _nameZh = State(initialValue: prefilledName)
        _unitLabel = State(initialValue: defaultUnitLabel)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: FitCycleLayout.cardVerticalSpacing) {
                    basicInfoCard
                    nutritionCard
                }
                .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
                .padding(.top, FitCycleLayout.pageVerticalPadding)
                .padding(.bottom, 96)
            }
            .scrollIndicators(.hidden)
            .background(Color(.systemGroupedBackground))
            .navigationTitle(FitCycleLocalization.string("自定义食物"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(FitCycleLocalization.string("取消")) { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    saveAndContinue()
                } label: {
                    Text(FitCycleLocalization.string("保存并添加"))
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(isValid ? Color("IntakeColor") : Color(.systemFill), in: RoundedRectangle(cornerRadius: FitCycleLayout.insetPanelRadius, style: .continuous))
                        .foregroundStyle(isValid ? .white : .secondary)
                }
                .disabled(!isValid)
                .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
                .padding(.top, 10)
                .padding(.bottom, 8)
                .background(.regularMaterial)
            }
            .navigationDestination(isPresented: $showPortionAdjust) {
                if let food = savedFood {
                    PortionAdjustView(source: .custom(food), mealType: mealType, date: date, syncsWater: syncsWater) {
                        dismiss()
                    }
                }
            }
        }
    }

    private var basicInfoCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label(FitCycleLocalization.string("基本信息"), systemImage: "fork.knife.circle.fill")
                .font(.headline)
                .foregroundStyle(Color("IntakeColor"))

            TextField(FitCycleLocalization.string("食物名称（必填）"), text: $nameZh)
                .font(.title3.weight(.semibold))
                .textFieldStyle(.plain)
                .padding(.vertical, 10)
                .padding(.horizontal, 12)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            TextField(FitCycleLocalization.string("英文名称（可选）"), text: $nameEn)
                .textFieldStyle(.plain)
                .padding(.vertical, 10)
                .padding(.horizontal, 12)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            Picker(FitCycleLocalization.string("分类"), selection: $selectedCategory) {
                ForEach(categories, id: \.key) { cat in
                    Text(cat.label).tag(cat.key)
                }
            }

            Divider()

            HStack {
                Text(FitCycleLocalization.string("单位"))
                    .foregroundStyle(.secondary)
                Spacer()
                TextField(FitCycleLocalization.string("1份"), text: $unitLabel)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 140)
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

    private var nutritionCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label(FitCycleLocalization.string("营养值（每份）"), systemImage: "list.bullet.rectangle")
                .font(.headline)
                .foregroundStyle(Color("IntakeColor"))

            HStack(alignment: .lastTextBaseline, spacing: 8) {
                TextField("0", text: $kcalText)
                    .keyboardType(.decimalPad)
                    .font(.system(size: 52, weight: .bold, design: .rounded))
                    .foregroundStyle(Color("IntakeColor"))
                    .multilineTextAlignment(.leading)
                    .monospacedDigit()
                Text(FitCycleLocalization.string("千卡"))
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(Color("IntakeColor").opacity(0.75))
                    .padding(.bottom, 8)
            }

            Divider()

            NutrientField(label: FitCycleLocalization.string("蛋白质"), text: $proteinText, unit: "g")
            NutrientField(label: FitCycleLocalization.string("碳水化合物"), text: $carbsText, unit: "g")
            NutrientField(label: FitCycleLocalization.string("脂肪"), text: $fatText, unit: "g")
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

    private func saveAndContinue() {
        let food = CustomFood(
            nameZh: nameZh.trimmingCharacters(in: .whitespaces),
            nameEn: nameEn.trimmingCharacters(in: .whitespaces),
            unitLabel: unitLabel.isEmpty ? defaultUnitLabel : unitLabel,
            kcalPerUnit: Double(kcalText) ?? 0,
            protein: Double(proteinText) ?? 0,
            carbs: Double(carbsText) ?? 0,
            fat: Double(fatText) ?? 0
        )
        modelContext.insert(food)
        savedFood = food
        showPortionAdjust = true
    }
}

private struct NutrientField: View {
    let label: String
    @Binding var text: String
    let unit: String

    var body: some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
            TextField("0", text: $text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 60)
                .font(.body.monospacedDigit().weight(.semibold))
            Text(unit)
                .foregroundStyle(.secondary)
        }
    }
}
