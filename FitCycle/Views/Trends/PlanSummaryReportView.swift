import SwiftUI
import UIKit
// UIKit is limited to UIImage/share-sheet rendering for the cycle report.

struct PlanSummaryReportView: View {
    let plan:        Plan
    let allFood:     [FoodEntry]
    let allExercise: [ExerciseEntry]
    let allWeights:  [WeightEntry]

    @Environment(\.dismiss) private var dismiss

    @State private var shareImage: UIImage?
    @State private var showingShareSheet = false

    // MARK: Stats

    private var planWeights: [WeightEntry] {
        allWeights.filter { $0.date >= plan.startDate }.sorted { $0.date < $1.date }
    }

    private var finalWeight: Double? { planWeights.last?.weightKg }

    private var totalLost: Double? {
        guard let final = finalWeight else { return nil }
        return plan.startWeightKg - final
    }

    private var lostPercent: Double? {
        guard let lost = totalLost, plan.startWeightKg > 0 else { return nil }
        return (lost / plan.startWeightKg) * 100
    }

    private var recordedDays: Int {
        let cal = Calendar.current
        var days = Set<Date>()
        for e in allFood     where e.date >= plan.startDate { days.insert(cal.startOfDay(for: e.date)) }
        for e in allExercise where e.date >= plan.startDate { days.insert(cal.startOfDay(for: e.date)) }
        return days.count
    }

    private var planExercise: [ExerciseEntry] { allExercise.filter { $0.date >= plan.startDate } }
    private var totalExerciseMin: Int   { Int(planExercise.reduce(0) { $0 + $1.durationMinutes }) }
    private var totalExerciseKcal: Double { planExercise.reduce(0) { $0 + $1.kcal } }

    private var avgDailyIntake: Double {
        let entries = allFood.filter { $0.date >= plan.startDate }
        let days    = Set(entries.map { Calendar.current.startOfDay(for: $0.date) })
        guard !days.isEmpty else { return 0 }
        return entries.reduce(0) { $0 + $1.kcal } / Double(days.count)
    }

    private var encouragement: String {
        guard let lost = totalLost else { return FitCycleLocalization.string("感谢坚持记录，继续保持！") }
        let target = max(0.01, plan.startWeightKg - plan.targetWeightKg)
        let ratio  = lost / target
        if ratio >= 1.0 { return FitCycleLocalization.string("太棒了！完全达成目标，你做到了！") }
        if ratio >= 0.5 { return FitCycleLocalization.string("不错！完成了一半以上的目标，坚持就是胜利！") }
        return FitCycleLocalization.string("每一步都算数，感谢坚持记录，下个周期继续！")
    }

    // MARK: Body

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: FitCycleLayout.cardVerticalSpacing) {
                    // Header
                    VStack(spacing: 8) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 52))
                            .foregroundStyle(Color("MilestoneColor"))
                        Text(FitCycleLocalization.string("周期总结")).font(.title.bold())
                        Text(planPeriodLabel)
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    .padding(.top, FitCycleLayout.cardPadding)

                    // Weight change
                    ReportBlock(title: FitCycleLocalization.string("体重变化"), icon: "scalemass.fill", iconColor: Color("WeightColor")) {
                        if let final = finalWeight, let lost = totalLost, let pct = lostPercent {
                            HStack(spacing: 0) {
                                ReportStat(label: FitCycleLocalization.string("起始"), value: String(format: "%.1f kg", plan.startWeightKg), color: .secondary)
                                Image(systemName: "arrow.right").foregroundStyle(.secondary).padding(.horizontal, 8)
                                ReportStat(label: FitCycleLocalization.string("最终"), value: String(format: "%.1f kg", final), color: Color("WeightColor"))
                            }
                            .padding(.bottom, 4)
                            Text(String(format: FitCycleLocalization.string("共减重 %.1f kg（%.1f%%）"), lost, pct))
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(Color("IntakeColor"))
                        } else {
                            Text(FitCycleLocalization.string("暂无体重记录")).foregroundStyle(.secondary).font(.subheadline)
                        }
                    }

                    // Exercise
                    ReportBlock(title: FitCycleLocalization.string("运动情况"), icon: "figure.run", iconColor: Color("BurnColor")) {
                        HStack {
                            ReportStat(label: FitCycleLocalization.string("总时长"), value: String(format: FitCycleLocalization.string("%lld 分钟"), totalExerciseMin), color: Color("BurnColor"))
                            ReportStat(label: FitCycleLocalization.string("总消耗"), value: String(format: "%lld kcal", Int(totalExerciseKcal)), color: Color("BurnColor").opacity(0.8))
                        }
                    }

                    // Consistency
                    ReportBlock(title: FitCycleLocalization.string("坚持记录"), icon: "calendar.badge.checkmark", iconColor: Color("IntakeColor")) {
                        HStack {
                            ReportStat(label: FitCycleLocalization.string("有记录天数"), value: String(format: FitCycleLocalization.string("%lld 天"), recordedDays), color: Color("IntakeColor"))
                            if avgDailyIntake > 0 {
                                ReportStat(label: FitCycleLocalization.string("日均摄入"), value: String(format: "%lld kcal", Int(avgDailyIntake)), color: .secondary)
                            }
                        }
                    }

                    // Encouragement
                    Text(encouragement)
                        .font(.body.italic())
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, FitCycleLayout.sectionSpacing)
                        .padding(.vertical, 4)
                }
                .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
                .padding(.bottom, 40)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(FitCycleLocalization.string("周期报告"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        renderShareImage()
                        showingShareSheet = true
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(FitCycleLocalization.string("完成")) { dismiss() }
                }
            }
            .sheet(isPresented: $showingShareSheet) {
                if let img = shareImage {
                    ActivityShareSheet(activityItems: [img])
                        .ignoresSafeArea()
                }
            }
        }
    }

    private var planPeriodLabel: String {
        let f = DateFormatter()
        f.locale = FitCycleLocalization.preferredLocale
        f.dateFormat = "yyyy.M.d"
        let cal = Calendar.current
        let end = cal.date(byAdding: .day, value: plan.duration.days - 1, to: plan.startDate)!
        return "\(f.string(from: plan.startDate)) — \(f.string(from: end))"
    }

    @MainActor
    private func renderShareImage() {
        let card = ReportShareCard(
            plan: plan,
            finalWeight: finalWeight,
            totalLost: totalLost,
            lostPercent: lostPercent,
            totalExerciseMin: totalExerciseMin,
            totalExerciseKcal: totalExerciseKcal,
            recordedDays: recordedDays,
            avgDailyIntake: avgDailyIntake,
            encouragement: encouragement,
            periodLabel: planPeriodLabel
        )
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3.0
        shareImage = renderer.uiImage
    }
}

// MARK: - Sub-views

private struct ReportBlock<Content: View>: View {
    let title:      String
    let icon:       String
    let iconColor:  Color
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.headline)
                .foregroundStyle(iconColor)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(FitCycleLayout.compactCardPadding)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: FitCycleLayout.insetPanelRadius, style: .continuous))
    }
}

private struct ReportStat: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3.weight(.bold).monospacedDigit())
                .foregroundStyle(color)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Shareable card (rendered via ImageRenderer)

private struct ReportShareCard: View {
    let plan:              Plan
    let finalWeight:       Double?
    let totalLost:         Double?
    let lostPercent:       Double?
    let totalExerciseMin:  Int
    let totalExerciseKcal: Double
    let recordedDays:      Int
    let avgDailyIntake:    Double
    let encouragement:     String
    let periodLabel:       String

    var body: some View {
        VStack(spacing: FitCycleLayout.cardVerticalSpacing) {
            // Header
            VStack(spacing: 6) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(Color("MilestoneColor"))
                Text(FitCycleLocalization.string("FitCycle 周期总结"))
                    .font(.title2.bold())
                Text(periodLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Divider()

            // Weight
            HStack {
                Label(FitCycleLocalization.string("体重变化"), systemImage: "scalemass.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color("WeightColor"))
                Spacer()
                if let final = finalWeight, let pct = lostPercent {
                    Text(String(format: "%.1f kg → %.1f kg（-%.1f%%）",
                                plan.startWeightKg, final, pct))
                        .font(.subheadline.monospacedDigit())
                } else {
                    Text(FitCycleLocalization.string("暂无数据")).font(.subheadline).foregroundStyle(.secondary)
                }
            }

            // Exercise
            HStack {
                Label(FitCycleLocalization.string("运动消耗"), systemImage: "figure.run")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color("BurnColor"))
                Spacer()
                Text(String(format: FitCycleLocalization.string("%lld 分钟 · %lld kcal"), totalExerciseMin, Int(totalExerciseKcal)))
                    .font(.subheadline.monospacedDigit())
            }

            // Consistency
            HStack {
                Label(FitCycleLocalization.string("有记录天数"), systemImage: "calendar.badge.checkmark")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color("IntakeColor"))
                Spacer()
                Text(String(format: FitCycleLocalization.string("%lld 天"), recordedDays))
                    .font(.subheadline.monospacedDigit())
            }

            Divider()

            Text(encouragement)
                .font(.footnote.italic())
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(FitCycleLayout.cardPadding)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: FitCycleLayout.cardRadius, style: .continuous))
        .frame(width: 320)
    }
}

// MARK: - UIActivityViewController wrapper

struct ActivityShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}
