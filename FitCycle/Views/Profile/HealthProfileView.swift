import SwiftUI
import SwiftData

struct HealthProfileView: View {
    @Bindable var profile: UserProfile
    let latestWeight: WeightEntry?
    let activePlan: Plan?

    private let engine = CalculationEngine()

    private var age: Int {
        Calendar.current.dateComponents([.year], from: profile.birthDate, to: Date()).year ?? 0
    }

    private var weightKg: Double? {
        latestWeight?.weightKg ?? activePlan?.startWeightKg
    }

    private var bmi: Double? {
        guard let weightKg else { return nil }
        return engine.calculateBMI(weightKg: weightKg, heightCm: profile.heightCm)
    }

    private var bmr: Double? {
        guard let weightKg else { return nil }
        return engine.calculateBMR(
            weightKg: weightKg,
            heightCm: profile.heightCm,
            age: max(age, 1),
            gender: profile.gender
        )
    }

    private var tdee: Double? {
        bmr.map { $0 * profile.activityLevel.coefficient }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: FitCycleLayout.cardVerticalSpacing) {
                ProfileHeroCard(profile: profile, weightText: weightText, bmi: bmi)

                VStack(spacing: FitCycleLayout.metricGridSpacing) {
                    HealthProfileMetricGrid(
                        age: age,
                        heightCm: profile.heightCm,
                        weightText: weightText,
                        bmiText: bmiText
                    )

                    HealthProfileDetailCard(
                        title: FitCycleLocalization.string("代谢估算"),
                        systemImage: "flame.fill",
                        tint: Color("BurnColor")
                    ) {
                        detailRow(FitCycleLocalization.string("基础代谢"), value: bmr.map { String(format: FitCycleLocalization.string("%.0f kcal/天"), $0) } ?? "—")
                        detailRow(FitCycleLocalization.string("日常消耗"), value: tdee.map { String(format: FitCycleLocalization.string("%.0f kcal/天"), $0) } ?? "—")
                        detailRow(FitCycleLocalization.string("活动水平"), value: profile.activityLevel.profileTitle)
                    }

                    HealthProfileDetailCard(
                        title: FitCycleLocalization.string("个人资料"),
                        systemImage: "person.text.rectangle.fill",
                        tint: Color.accentColor
                    ) {
                        detailRow(FitCycleLocalization.string("性别"), value: profile.gender.profileTitle)
                        detailRow(FitCycleLocalization.string("出生日期"), value: FitCycleLocalization.formattedMonthDay(profile.birthDate, includeYear: true))
                        detailRow(FitCycleLocalization.string("体重单位"), value: profile.preferredWeightUnit.title)
                    }
                }
            }
            .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
            .padding(.vertical, FitCycleLayout.pageVerticalPadding)
        }
        .scrollIndicators(.hidden)
        .background(Color(.systemGroupedBackground))
        .navigationTitle(FitCycleLocalization.string("身体档案"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    EditProfileView(profile: profile)
                } label: {
                    Text(FitCycleLocalization.string("编辑"))
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private var weightText: String {
        guard let weightKg else { return "—" }
        return profile.preferredWeightUnit.formatted(kg: weightKg)
    }

    private var bmiText: String {
        bmi.map { String(format: "%.1f", $0) } ?? "—"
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
}

struct ProfileSummaryCard: View {
    let profile: UserProfile
    let latestWeight: WeightEntry?
    let activePlan: Plan?

    private let engine = CalculationEngine()

    private var age: Int {
        Calendar.current.dateComponents([.year], from: profile.birthDate, to: Date()).year ?? 0
    }

    private var weightKg: Double? {
        latestWeight?.weightKg ?? activePlan?.startWeightKg
    }

    private var bmi: Double? {
        guard let weightKg else { return nil }
        return engine.calculateBMI(weightKg: weightKg, heightCm: profile.heightCm)
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(profile.gender.profileColor.opacity(0.14))
                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: FitCycleLayout.summaryIconFontSize, weight: .semibold))
                    .foregroundStyle(profile.gender.profileColor)
            }
            .frame(width: FitCycleLayout.summaryIconSize, height: FitCycleLayout.summaryIconSize)

            VStack(alignment: .leading, spacing: 6) {
                Text(profile.nickname.trimmingCharacters(in: .whitespaces).isEmpty ? FitCycleLocalization.string("身体数据") : profile.nickname)
                    .font(.headline)
                    .foregroundStyle(.primary)
                HStack(spacing: 8) {
                    Text(String(format: FitCycleLocalization.string("%lld 岁"), age))
                    Text(String(format: "%.0f cm", profile.heightCm))
                    Text(weightText)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("BMI")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(bmi.map { String(format: "%.1f", $0) } ?? "—")
                    .font(.title3.weight(.bold).monospacedDigit())
                    .foregroundStyle(Color("BMIColor"))
            }
        }
        .fitCycleProfileSummaryFrame()
        .contentShape(Rectangle())
    }

    private var weightText: String {
        guard let weightKg else { return "—" }
        return profile.preferredWeightUnit.formatted(kg: weightKg)
    }
}

private struct ProfileHeroCard: View {
    let profile: UserProfile
    let weightText: String
    let bmi: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(profile.nickname.trimmingCharacters(in: .whitespaces).isEmpty ? FitCycleLocalization.string("你的身体档案") : profile.nickname)
                        .font(.title2.weight(.bold))
                    Text(FitCycleLocalization.string("用于预算、趋势和安全校验"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "heart.text.square.fill")
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(profile.gender.profileColor)
            }

            HStack(alignment: .lastTextBaseline, spacing: 6) {
                FitCycleMetricValue(
                    value: weightText,
                    unit: "",
                    tint: Color("WeightColor")
                )
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                    Text("BMI")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    FitCycleMetricValue(
                        value: bmi.map { String(format: "%.1f", $0) } ?? "—",
                        unit: "",
                        tint: Color("BMIColor"),
                        valueSize: 28
                    )
                }
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

}

private struct HealthProfileMetricGrid: View {
    let age: Int
    let heightCm: Double
    let weightText: String
    let bmiText: String

    var body: some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: FitCycleLayout.metricGridSpacing), count: 2),
            spacing: FitCycleLayout.metricGridSpacing
        ) {
            metric(FitCycleLocalization.string("年龄"), value: "\(age)", unit: FitCycleLocalization.string("岁"), color: Color.accentColor)
            metric(FitCycleLocalization.string("身高"), value: String(format: "%.0f", heightCm), unit: "cm", color: Color("IntakeColor"))
            metric(FitCycleLocalization.string("体重"), value: weightText, unit: "", color: Color("WeightColor"))
            metric("BMI", value: bmiText, unit: "", color: Color("BMIColor"))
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
}

private struct HealthProfileDetailCard<Content: View>: View {
    let title: String
    let systemImage: String
    let tint: Color
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(title, systemImage: systemImage)
                .font(.headline)
                .foregroundStyle(tint)
            VStack(spacing: 12) {
                content
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }
}

private extension Gender {
    var profileTitle: String {
        switch self {
        case .male:   return FitCycleLocalization.string("男")
        case .female: return FitCycleLocalization.string("女")
        }
    }

    var profileColor: Color {
        switch self {
        case .male:   return Color("ProfileMaleColor")
        case .female: return Color("ProfileFemaleColor")
        }
    }
}

private extension ActivityLevel {
    var profileTitle: String {
        switch self {
        case .sedentary: return FitCycleLocalization.string("久坐")
        case .light:     return FitCycleLocalization.string("轻度活动")
        case .moderate:  return FitCycleLocalization.string("中度活动")
        case .active:    return FitCycleLocalization.string("高强度活动")
        }
    }
}
