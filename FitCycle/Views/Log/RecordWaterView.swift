import SwiftUI
import SwiftData

struct RecordWaterView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let date: Date

    @State private var milliliters: Double = 300
    @State private var showHealthKitError = false
    @State private var hapticTrigger = false

    var body: some View {
        ScrollView {
            VStack(spacing: FitCycleLayout.cardVerticalSpacing) {
                headerCard
                amountCard
                drinkShortcutCard
            }
            .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
            .padding(.top, FitCycleLayout.pageVerticalPadding)
            .padding(.bottom, 96)
        }
        .scrollIndicators(.hidden)
        .background(Color(.systemGroupedBackground))
        .navigationTitle(FitCycleLocalization.string("记录饮水"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(FitCycleLocalization.string("取消")) { dismiss() }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                addWater()
            } label: {
                Text(FitCycleLocalization.string("添加饮水"))
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(Color("BMIColor"), in: RoundedRectangle(cornerRadius: FitCycleLayout.insetPanelRadius, style: .continuous))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .background(.regularMaterial)
        }
        .sensoryFeedback(.success, trigger: hapticTrigger)
        .alert(FitCycleLocalization.string("未能写入 Apple 健康"), isPresented: $showHealthKitError) {
            Button(FitCycleLocalization.string("好"), role: .cancel) {}
        } message: {
            Text(FitCycleLocalization.string("饮水记录已保存在 FitCycle，本次未同步到 Apple 健康。"))
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                Image(systemName: "drop.fill")
                    .font(.title2)
                    .foregroundStyle(Color("BMIColor"))
                    .frame(width: 44, height: 44)
                    .background(Color("BMIColor").opacity(0.12), in: RoundedRectangle(cornerRadius: FitCycleLayout.insetPanelRadius, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text(FitCycleLocalization.string("清水补给"))
                        .font(.headline)
                    Text(FitCycleLocalization.string("会计入今日饮水进度"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            HStack(alignment: .lastTextBaseline, spacing: 8) {
                Text("\(Int(milliliters))")
                    .font(.system(size: 58, weight: .bold, design: .rounded))
                    .foregroundStyle(Color("BMIColor"))
                    .monospacedDigit()
                Text("ml")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(Color("BMIColor").opacity(0.75))
                    .padding(.bottom, 8)
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

    private var amountCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            Label(FitCycleLocalization.string("饮水量"), systemImage: "waterbottle.fill")
                .font(.headline)

            HStack(spacing: 10) {
                quickAmountButton(200)
                quickAmountButton(300)
                quickAmountButton(500)
            }

            Slider(value: $milliliters, in: 100...1000, step: 50)
                .tint(Color("BMIColor"))

            Stepper(value: $milliliters, in: 100...1000, step: 50) {
                Text(FitCycleLocalization.string("每次 50 ml 微调"))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

    private var drinkShortcutCard: some View {
        NavigationLink {
            DrinkPickerView(mealType: .snack, date: date)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "cup.and.saucer.fill")
                    .font(.title3)
                    .foregroundStyle(Color("BMIColor"))
                    .frame(width: 36, height: 36)
                    .background(Color("BMIColor").opacity(0.12), in: RoundedRectangle(cornerRadius: FitCycleLayout.insetPanelRadius, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(FitCycleLocalization.string("选择饮品"))
                        .font(.body.weight(.medium))
                    Text(FitCycleLocalization.string("咖啡、茶、奶茶、果汁等会记录热量"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(FitCycleLayout.cardPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fitCycleCard()
        }
        .buttonStyle(.plain)
    }

    private func quickAmountButton(_ amount: Double) -> some View {
        Button {
            milliliters = amount
        } label: {
            Text("\(Int(amount)) ml")
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    milliliters == amount ? Color("BMIColor").opacity(0.16) : Color(.secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: FitCycleLayout.insetPanelRadius, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: FitCycleLayout.insetPanelRadius, style: .continuous)
                        .stroke(milliliters == amount ? Color("BMIColor").opacity(0.5) : Color(.separator), lineWidth: 0.5)
                )
        }
        .buttonStyle(.plain)
    }

    private func addWater() {
        let entry = WaterEntry(date: date, milliliters: milliliters)
        modelContext.insert(entry)
        hapticTrigger.toggle()

        Task {
            do {
                try await HealthKitService.shared.writeWater(milliliters / 1000, date: date)
            } catch {
                await MainActor.run {
                    showHealthKitError = true
                }
            }
        }

        dismiss()
    }
}
