import SwiftUI

struct AboutView: View {
    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private var build: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: FitCycleLayout.cardVerticalSpacing) {
                heroCard
                philosophyCard
                privacyCard
                technicalCard
                supportCard
                footer
            }
            .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
            .padding(.vertical, FitCycleLayout.pageVerticalPadding)
        }
        .scrollIndicators(.hidden)
        .background(Color(.systemGroupedBackground))
        .navigationTitle(FitCycleLocalization.string("关于 FitCycle"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("FitCycle")
                        .font(.title2.weight(.bold))
                    Text(FitCycleLocalization.string("周期制减脂记录"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "figure.run.circle.fill")
                    .font(.system(size: 38, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
            }

            HStack(alignment: .lastTextBaseline, spacing: 6) {
                FitCycleMetricValue(
                    value: "v\(version)",
                    unit: "",
                    tint: Color.accentColor
                )
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                    Text("Build")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    FitCycleMetricValue(
                        value: build,
                        unit: "",
                        tint: .secondary,
                        valueSize: 28
                    )
                }
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

    private var philosophyCard: some View {
        infoCard(title: FitCycleLocalization.string("理念"), icon: "sparkles", tint: Color("IntakeColor")) {
            Text(FitCycleLocalization.string("减脂不需要复杂的算法或昂贵的订阅。FitCycle 专注一件事：在你设定的周期里，帮你看清每天的热量缺口。科学、克制、有效。"))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var privacyCard: some View {
        infoCard(title: FitCycleLocalization.string("隐私"), icon: "lock.shield.fill", tint: Color.accentColor) {
            VStack(spacing: 12) {
                detailRow(FitCycleLocalization.string("数据存储"), value: FitCycleLocalization.string("全部在本设备"))
                detailRow(FitCycleLocalization.string("账号体系"), value: FitCycleLocalization.string("无"))
                detailRow(FitCycleLocalization.string("Apple 健康"), value: FitCycleLocalization.string("授权后读取"))
                Text(FitCycleLocalization.string("不上传，不分析，不出售。健康数据权限可随时在系统设置中撤销。"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var technicalCard: some View {
        infoCard(title: FitCycleLocalization.string("技术"), icon: "cpu.fill", tint: Color("BMIColor")) {
            VStack(spacing: 12) {
                detailRow(FitCycleLocalization.string("平台"), value: "iOS 26.0+")
                detailRow(FitCycleLocalization.string("数据存储"), value: "SwiftData")
                detailRow(FitCycleLocalization.string("健康数据"), value: "HealthKit")
                detailRow(FitCycleLocalization.string("第三方依赖"), value: FitCycleLocalization.string("无"))
            }
        }
    }

    private var supportCard: some View {
        infoCard(title: FitCycleLocalization.string("支持"), icon: "heart.fill", tint: Color("MilestoneColor")) {
            NavigationLink {
                SupportDeveloperView()
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "gift.fill")
                        .font(.title3)
                        .foregroundStyle(Color("MilestoneColor"))
                        .frame(width: 28)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(FitCycleLocalization.string("支持开发者"))
                            .font(.body.weight(.medium))
                            .foregroundStyle(.primary)
                        Text(FitCycleLocalization.string("自愿 Tip Jar，不解锁额外功能"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
            }
            .buttonStyle(.plain)
        }
    }

    private var footer: some View {
        Text(FitCycleLocalization.string("© 2026 FitCycle. 保留所有权利。"))
            .font(.caption)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.vertical, 8)
    }

    private func infoCard<Content: View>(
        title: String,
        icon: String,
        tint: Color,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(title, systemImage: icon)
                .font(.headline)
                .foregroundStyle(tint)
            content()
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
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
