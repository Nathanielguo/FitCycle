import SwiftUI

struct ProfileSettingsView: View {
    let profile: UserProfile?
    let activePlan: Plan?
    let latestWeight: WeightEntry?

    @Environment(\.openURL) private var openURL
    @AppStorage("app_language") private var appLanguage = ""
    @AppStorage("app_appearance") private var appAppearance = ""
    @AppStorage("healthKitRequested") private var healthKitRequested = false

    @State private var isReauthorizing = false

    private var healthAvailable: Bool {
        HealthKitService.shared.isHealthDataAvailable()
    }

    var body: some View {
        ScrollView {
            VStack(spacing: FitCycleLayout.cardVerticalSpacing) {
                heroCard
                onboardingCard
                appearanceCard
                languageCard
                remindersCard
                healthKitCard
            }
            .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
            .padding(.vertical, FitCycleLayout.pageVerticalPadding)
        }
        .scrollIndicators(.hidden)
        .background(Color(.systemGroupedBackground))
        .navigationTitle(FitCycleLocalization.string("设置"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(FitCycleLocalization.string("FitCycle 设置"))
                        .font(.title2.weight(.bold))
                        .fitCycleCompactText(lines: 1, minimumScale: 0.82)
                    Text(FitCycleLocalization.string("引导配置、外观、提醒和健康数据"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fitCycleCompactText(lines: 2, minimumScale: 0.82)
                }
                .layoutPriority(1)
                Spacer()
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

    @ViewBuilder
    private var onboardingCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(FitCycleLocalization.string("欢迎引导"), systemImage: "sparkles.rectangle.stack.fill")
                .font(.headline)
                .foregroundStyle(Color.accentColor)
                .fitCycleCompactText(lines: 1, minimumScale: 0.78)

            NavigationLink {
                OnboardingContainerView(
                    profile: profile,
                    plan: activePlan,
                    latestWeight: latestWeight
                )
            } label: {
                settingsRow(
                    title: FitCycleLocalization.string("重看欢迎引导"),
                    subtitle: FitCycleLocalization.string("按步骤查看介绍，并修改基础信息、目标和偏好"),
                    icon: "rectangle.stack.badge.play.fill",
                    tint: Color.accentColor
                )
            }
            .buttonStyle(.plain)
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

    @ViewBuilder
    private var appearanceCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(FitCycleLocalization.string("外观"), systemImage: "paintpalette.fill")
                .font(.headline)
                .foregroundStyle(Color.accentColor)
                .fitCycleCompactText(lines: 1, minimumScale: 0.78)

            if let profile {
                Picker(FitCycleLocalization.string("外观"), selection: Binding(
                    get: { profile.appearance },
                    set: { applyAppearance($0, to: profile) }
                )) {
                    Text(FitCycleLocalization.string("跟随系统")).tag(AppearanceMode.system)
                    Text(FitCycleLocalization.string("浅色")).tag(AppearanceMode.light)
                    Text(FitCycleLocalization.string("深色")).tag(AppearanceMode.dark)
                }
                .pickerStyle(.segmented)
            } else {
                Text(FitCycleLocalization.string("暂无档案"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

    @ViewBuilder
    private var languageCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(FitCycleLocalization.string("语言"), systemImage: "character.book.closed.fill")
                .font(.headline)
                .foregroundStyle(Color("BMIColor"))
                .fitCycleCompactText(lines: 1, minimumScale: 0.78)

            if let profile {
                Picker(FitCycleLocalization.string("语言"), selection: Binding(
                    get: { profile.language },
                    set: { applyLanguage($0, to: profile) }
                )) {
                    Text(FitCycleLocalization.string("简体中文")).tag(AppLanguage.zhHans)
                    Text("English").tag(AppLanguage.en)
                }
                .pickerStyle(.segmented)
            } else {
                Text(FitCycleLocalization.string("暂无档案"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

    private var remindersCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(FitCycleLocalization.string("提醒"), systemImage: "bell.badge.fill")
                .font(.headline)
                .foregroundStyle(Color("MilestoneColor"))
                .fitCycleCompactText(lines: 1, minimumScale: 0.78)

            NavigationLink {
                RemindersSettingsView()
            } label: {
                settingsRow(
                    title: FitCycleLocalization.string("提醒设置"),
                    subtitle: FitCycleLocalization.string("称重、饮食、断食与放纵日"),
                    icon: "clock.fill",
                    tint: Color("MilestoneColor")
                )
            }
            .buttonStyle(.plain)
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

    private var healthKitCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(FitCycleLocalization.string("健康数据"), systemImage: "heart.fill")
                .font(.headline)
                .foregroundStyle(healthAvailable && healthKitRequested ? .pink : .secondary)
                .fitCycleCompactText(lines: 1, minimumScale: 0.78)

            HStack(spacing: 12) {
                Image(systemName: healthAvailable && healthKitRequested ? "checkmark.circle.fill" : "function")
                    .font(.title3)
                    .foregroundStyle(healthAvailable && healthKitRequested ? Color("IntakeColor") : Color("TrendOrangeColor"))
                    .frame(width: 28)

                VStack(alignment: .leading, spacing: 3) {
                    Text(healthAvailable && healthKitRequested ? FitCycleLocalization.string("已连接 Apple 健康") : FitCycleLocalization.string("手动与估算模式"))
                        .font(.body.weight(.medium))
                        .fitCycleCompactText(lines: 1, minimumScale: 0.78)
                    Text(healthAvailable ? FitCycleLocalization.string("拒绝授权不影响手动记录") : FitCycleLocalization.string("此设备将使用手动记录和活动水平估算"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fitCycleCompactText(lines: 2, minimumScale: 0.78)
                }
                .layoutPriority(1)

                Spacer()
            }

            if healthAvailable {
                Button {
                    reauthorize()
                } label: {
                    HStack {
                        if isReauthorizing {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.clockwise.circle.fill")
                        }
                        Text(healthKitRequested ? FitCycleLocalization.string("重新授权") : FitCycleLocalization.string("前往授权"))
                            .fontWeight(.semibold)
                            .fitCycleCompactText(lines: 1, minimumScale: 0.78)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(Color.accentColor.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: FitCycleLayout.insetPanelRadius, style: .continuous))
                }
                .disabled(isReauthorizing)
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

    private func settingsRow(title: String, subtitle: String, icon: String, tint: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(tint)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary)
                    .fitCycleCompactText(lines: 1, minimumScale: 0.78)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fitCycleCompactText(lines: 2, minimumScale: 0.78)
            }
            .layoutPriority(1)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .contentShape(Rectangle())
    }

    private func reauthorize() {
        isReauthorizing = true
        Task {
            try? await HealthKitService.shared.requestAuthorization()
            healthKitRequested = true
            isReauthorizing = false
            if let url = URL(string: UIApplication.openSettingsURLString) {
                openURL(url)
            }
        }
    }

    private func applyAppearance(_ mode: AppearanceMode, to profile: UserProfile) {
        profile.appearance = mode
        appAppearance = mode == .system ? "" : mode.rawValue
    }

    private func applyLanguage(_ lang: AppLanguage, to profile: UserProfile) {
        profile.language = lang
        appLanguage = lang == .zhHans ? "zh-Hans" : "en"
    }
}
