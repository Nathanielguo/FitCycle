import SwiftUI
import SwiftData

struct EditProfileView: View {
    @Bindable var profile: UserProfile
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FitCycleLayout.cardVerticalSpacing) {
                introCard

                editSection(FitCycleLocalization.string("个人信息")) {
                    nicknameCard
                    genderCard
                    birthDateCard
                }

                editSection(FitCycleLocalization.string("身体信息")) {
                    heightCard
                    unitCard
                }

                editSection(FitCycleLocalization.string("活动水平")) {
                    VStack(spacing: 12) {
                        ForEach(ActivityLevel.allCases, id: \.self) { level in
                            activityButton(level)
                        }
                    }
                }
            }
            .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
            .padding(.top, FitCycleLayout.pageVerticalPadding)
            .padding(.bottom, 28)
        }
        .scrollIndicators(.hidden)
        .background(Color(.systemGroupedBackground))
        .navigationTitle(FitCycleLocalization.string("编辑档案"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(FitCycleLocalization.string("完成")) { dismiss() }
            }
        }
    }

    private var introCard: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: "person.text.rectangle.fill")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(Color.accentColor)
                .frame(width: 48, height: 48)
                .background(Color.accentColor.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: FitCycleLayout.insetPanelRadius, style: .continuous))

            VStack(alignment: .leading, spacing: 6) {
                Text(FitCycleLocalization.string("档案会影响每日预算、BMI 与趋势判断"))
                    .font(.headline)
                Text(FitCycleLocalization.string("建议只在身体数据或生活方式明显变化时调整。体重请通过「记录体重」新增记录。"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .onboardingGlassCard()
    }

    private var nicknameCard: some View {
        editCard {
            VStack(alignment: .leading, spacing: 10) {
                Label(FitCycleLocalization.string("昵称（可选）"), systemImage: "text.quote")
                    .font(.headline)

                TextField(FitCycleLocalization.string("用于问候语"), text: $profile.nickname)
                    .font(.title3)
                    .submitLabel(.done)
                    .textFieldStyle(.plain)
            }
        }
    }

    private var genderCard: some View {
        editCard {
            VStack(alignment: .leading, spacing: 12) {
                Label(FitCycleLocalization.string("性别"), systemImage: "person.2.fill")
                    .font(.headline)

                Picker(FitCycleLocalization.string("性别"), selection: $profile.gender) {
                    Text(FitCycleLocalization.string("男")).tag(Gender.male)
                    Text(FitCycleLocalization.string("女")).tag(Gender.female)
                }
                .pickerStyle(.segmented)
                .tint(profile.gender.editProfileTint)
            }
        }
    }

    private var birthDateCard: some View {
        editCard {
            DatePicker(
                FitCycleLocalization.string("出生日期"),
                selection: $profile.birthDate,
                in: birthDateRange,
                displayedComponents: .date
            )
            .font(.headline)
        }
    }

    private var heightCard: some View {
        editCard {
            VStack(alignment: .leading, spacing: 12) {
                Text(FitCycleLocalization.string("身高"))
                    .font(.headline)

                HStack(alignment: .lastTextBaseline, spacing: 4) {
                    TextField("170", value: $profile.heightCm, format: .number.precision(.fractionLength(1)))
                        .keyboardType(.decimalPad)
                        .font(.system(size: 42, weight: .bold, design: .rounded))
                        .foregroundStyle(Color("BMIColor"))
                        .monospacedDigit()
                    Text("cm")
                        .font(.title3.weight(.medium))
                        .foregroundStyle(Color("BMIColor").opacity(0.8))
                }

                Stepper("", value: $profile.heightCm, in: 100...230, step: 0.5)
                    .labelsHidden()
            }
        }
    }

    private var unitCard: some View {
        editCard {
            VStack(alignment: .leading, spacing: 12) {
                Label(FitCycleLocalization.string("体重单位"), systemImage: "scalemass.fill")
                    .font(.headline)

                Picker(FitCycleLocalization.string("体重单位"), selection: weightUnitBinding) {
                    ForEach(WeightDisplayUnit.allCases, id: \.self) { unit in
                        Text(unit.title).tag(unit)
                    }
                }
                .pickerStyle(.segmented)
                .tint(Color("WeightColor"))
            }
        }
    }

    private func activityButton(_ level: ActivityLevel) -> some View {
        Button {
            profile.activityLevel = level
        } label: {
            OnboardingChoiceRow(
                icon: level.profileIcon,
                title: level.profileTitle,
                subtitle: level.profileSubtitle,
                tint: Color("BurnColor"),
                isSelected: profile.activityLevel == level
            )
        }
        .buttonStyle(.plain)
    }

    private func editSection<Content: View>(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
                .foregroundStyle(.secondary)
                .padding(.leading, 4)

            content()
        }
    }

    private func editCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(FitCycleLayout.cardPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .onboardingGlassCard()
    }

    private var weightUnitBinding: Binding<WeightDisplayUnit> {
        Binding(
            get: { profile.preferredWeightUnit },
            set: { profile.preferredWeightUnit = $0 }
        )
    }

    private var birthDateRange: ClosedRange<Date> {
        let minDate = Calendar.current.date(byAdding: .year, value: -120, to: Date()) ?? Date()
        let maxDate = Calendar.current.date(byAdding: .year, value: -10, to: Date()) ?? Date()
        return minDate...maxDate
    }
}

private extension Gender {
    var editProfileTint: Color {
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

    var profileSubtitle: String {
        switch self {
        case .sedentary: return FitCycleLocalization.string("久坐办公，日常活动较少")
        case .light:     return FitCycleLocalization.string("每周 1-3 次轻运动")
        case .moderate:  return FitCycleLocalization.string("每周 3-5 次规律运动")
        case .active:    return FitCycleLocalization.string("高频运动或体力工作")
        }
    }

    var profileIcon: String {
        switch self {
        case .sedentary: return "chair.lounge.fill"
        case .light:     return "figure.walk"
        case .moderate:  return "figure.run"
        case .active:    return "figure.highintensity.intervaltraining"
        }
    }
}
