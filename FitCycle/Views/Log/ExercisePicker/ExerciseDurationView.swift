import SwiftUI
import SwiftData

struct ExerciseDurationView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(MilestoneService.self) private var milestoneService

    let exercise: ExerciseItem
    let weightKg: Double
    let date: Date

    @State private var durationMinutes: Double = 30
    @State private var hapticTrigger = false

    private var kcal: Double {
        exercise.met * weightKg * (durationMinutes / 60)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: FitCycleLayout.cardVerticalSpacing) {
                headerCard
                durationCard
                detailCard
            }
            .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
            .padding(.top, FitCycleLayout.pageVerticalPadding)
            .padding(.bottom, 96)
        }
        .scrollIndicators(.hidden)
        .background(Color(.systemGroupedBackground))
        .navigationTitle(FitCycleLocalization.string("记录运动"))
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.success, trigger: hapticTrigger)
        .safeAreaInset(edge: .bottom) {
            Button {
                addEntry()
            } label: {
                Text(FitCycleLocalization.string("添加运动"))
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(Color("BurnColor"), in: RoundedRectangle(cornerRadius: FitCycleLayout.insetPanelRadius, style: .continuous))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .background(.regularMaterial)
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                Image(systemName: exercise.symbol)
                    .font(.title2)
                    .foregroundStyle(Color("BurnColor"))
                    .frame(width: 44, height: 44)
                    .background(Color("BurnColor").opacity(0.12), in: RoundedRectangle(cornerRadius: FitCycleLayout.insetPanelRadius, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text(exercise.displayName)
                        .font(.headline)
                    Text(FitCycleLocalization.string("预计消耗"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            HStack(alignment: .lastTextBaseline, spacing: 8) {
                Text("\(Int(kcal))")
                    .font(.system(size: 58, weight: .bold, design: .rounded))
                    .foregroundStyle(Color("BurnColor"))
                    .monospacedDigit()
                Text(FitCycleLocalization.string("千卡"))
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(Color("BurnColor").opacity(0.75))
                    .padding(.bottom, 8)
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

    private var durationCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            Label(FitCycleLocalization.string("运动时长"), systemImage: "timer")
                .font(.headline)

            HStack(alignment: .lastTextBaseline, spacing: 8) {
                Text("\(Int(durationMinutes))")
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .foregroundStyle(Color("BurnColor"))
                    .monospacedDigit()
                Text(FitCycleLocalization.string("分钟"))
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color("BurnColor").opacity(0.75))
                    .padding(.bottom, 6)
            }

            Slider(value: $durationMinutes, in: 5...180, step: 5)
                .tint(Color("BurnColor"))

            HStack(spacing: 12) {
                durationStepButton(systemName: "minus", delta: -5)
                Stepper(FitCycleLocalization.string("微调"), value: $durationMinutes, in: 5...180, step: 5)
                    .labelsHidden()
                durationStepButton(systemName: "plus", delta: 5)
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

    private var detailCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label(FitCycleLocalization.string("记录详情"), systemImage: "bolt.fill")
                .font(.headline)

            metricRow(title: FitCycleLocalization.string("MET 值"), value: String(format: "%.1f", exercise.met), color: .secondary)
            Divider()
            metricRow(title: FitCycleLocalization.string("体重参考"), value: String(format: "%.1f kg", weightKg), color: .secondary)
            metricRow(title: FitCycleLocalization.string("每小时约"), value: String(format: FitCycleLocalization.string("%lld 千卡"), Int(exercise.met * weightKg)), color: Color("BurnColor"))
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

    private func durationStepButton(systemName: String, delta: Double) -> some View {
        Button {
            durationMinutes = min(max(durationMinutes + delta, 5), 180)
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

    private func addEntry() {
        let entry = ExerciseEntry(
            date: date,
            exerciseId: exercise.id,
            exerciseNameZh: exercise.displayName,
            durationMinutes: durationMinutes,
            kcal: kcal,
            source: .manual
        )
        modelContext.insert(entry)
        milestoneService.check(context: modelContext)
        hapticTrigger.toggle()
        dismiss()
    }
}
