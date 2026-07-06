import SwiftUI

// MARK: - Data model

private struct DietMethod: Identifiable {
    let id = UUID()
    let kind: DietMethodKind
    let icon: String
    let iconColor: Color

    var name: String { kind.name }
    var subtitle: String { kind.subtitle }
}

private enum DietMethodKind {
    case sixteenEight
    case twentyFour
    case extendedFast
    case cheatDay

    var name: String {
        switch self {
        case .sixteenEight: return FitCycleLocalization.string("16+8 轻断食")
        case .twentyFour: return FitCycleLocalization.string("20+4 进阶断食")
        case .extendedFast: return FitCycleLocalization.string("3日/5日断食")
        case .cheatDay: return FitCycleLocalization.string("放纵餐 / 放纵日")
        }
    }

    var subtitle: String {
        switch self {
        case .sixteenEight: return FitCycleLocalization.string("最流行的入门断食方案")
        case .twentyFour: return FitCycleLocalization.string("适合有断食经验的进阶者")
        case .extendedFast: return FitCycleLocalization.string("可短期体验·强风险提醒")
        case .cheatDay: return FitCycleLocalization.string("周均缺口宽容策略")
        }
    }
}

private let allMethods: [DietMethod] = [
    DietMethod(kind: .sixteenEight, icon: "clock.fill", iconColor: Color("IntakeColor")),
    DietMethod(kind: .twentyFour, icon: "clock.badge.checkmark.fill", iconColor: Color("BurnColor")),
    DietMethod(kind: .extendedFast, icon: "exclamationmark.triangle.fill", iconColor: .orange),
    DietMethod(kind: .cheatDay, icon: "party.popper.fill", iconColor: Color("MilestoneColor")),
]

// MARK: - Root list

struct DietMethodsView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: FitCycleLayout.cardVerticalSpacing) {
                heroCard

                VStack(alignment: .leading, spacing: 14) {
                    Label(FitCycleLocalization.string("饮食方法"), systemImage: "book.fill")
                        .font(.headline)
                        .foregroundStyle(Color.accentColor)

                    ForEach(allMethods) { method in
                        NavigationLink {
                            DietMethodDetailView(method: method)
                        } label: {
                            methodRow(method)
                        }
                        .buttonStyle(.plain)

                        if method.id != allMethods.last?.id {
                            Divider()
                        }
                    }
                }
                .padding(FitCycleLayout.cardPadding)
                .fitCycleCard()
            }
            .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
            .padding(.vertical, FitCycleLayout.pageVerticalPadding)
        }
        .scrollIndicators(.hidden)
        .background(Color(.systemGroupedBackground))
        .navigationTitle(FitCycleLocalization.string("饮食法参考"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(FitCycleLocalization.string("饮食参考"))
                        .font(.title2.weight(.bold))
                    Text(FitCycleLocalization.string("了解常见饮食策略，记录仍以热量缺口为核心"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "fork.knife.circle.fill")
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

    private func methodRow(_ method: DietMethod) -> some View {
        HStack(spacing: 12) {
            Image(systemName: method.icon)
                .font(.title3)
                .foregroundStyle(method.iconColor)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 3) {
                Text(method.name)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary)
                Text(method.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .contentShape(Rectangle())
    }
}

// MARK: - Detail view

private struct DietMethodDetailView: View {
    let method: DietMethod

    @AppStorage("reminder_extendedFastEnabled") private var extendedFastEnabled = false
    @AppStorage("reminder_extendedFastMode") private var extendedFastMode = "3_day"
    @AppStorage("reminder_extendedFastStartDate") private var extendedFastStartDate = 0.0
    @AppStorage("reminder_extendedFastMorningHour") private var extendedFastMorningHour = 9
    @AppStorage("reminder_extendedFastMorningMinute") private var extendedFastMorningMinute = 0
    @AppStorage("reminder_extendedFastEveningHour") private var extendedFastEveningHour = 20
    @AppStorage("reminder_extendedFastEveningMinute") private var extendedFastEveningMinute = 30

    @State private var showExtendedFastStartConfirm = false
    @State private var showExtendedFastStopConfirm = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FitCycleLayout.sectionSpacing) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(method.name)
                                .font(.title2.weight(.bold))
                            Text(method.subtitle)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: method.icon)
                            .font(.system(size: 34, weight: .semibold))
                            .foregroundStyle(method.iconColor)
                    }
                }
                .padding(FitCycleLayout.cardPadding)
                .fitCycleCard()

                switch method.kind {
                case .sixteenEight: content168()
                case .twentyFour: content204()
                case .extendedFast: contentExtended()
                case .cheatDay: contentCheatDay()
                }
            }
            .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
            .padding(.vertical, FitCycleLayout.cardVerticalSpacing)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(method.name)
        .navigationBarTitleDisplayMode(.inline)
        .alert(FitCycleLocalization.string("确认开启多日断食体验？"), isPresented: $showExtendedFastStartConfirm) {
            Button(FitCycleLocalization.string("取消"), role: .cancel) {}
            Button(FitCycleLocalization.string("我已了解风险，开启提醒"), role: .destructive) {
                startExtendedFastExperience()
            }
        } message: {
            Text(FitCycleLocalization.string("这不是医疗建议，也不是减重计划。若你未获得医生确认，或有低血糖、糖尿病、孕期/哺乳期、饮食障碍史、未成年、BMI 偏低等情况，请不要开启。"))
        }
        .alert(FitCycleLocalization.string("停止多日断食提醒？"), isPresented: $showExtendedFastStopConfirm) {
            Button(FitCycleLocalization.string("取消"), role: .cancel) {}
            Button(FitCycleLocalization.string("停止提醒"), role: .destructive) {
                stopExtendedFastExperience()
            }
        } message: {
            Text(FitCycleLocalization.string("停止后会取消后续多日断食安全提醒，不影响普通饮食、饮水或轻断食提醒。"))
        }
        .onChange(of: extendedFastMode) { _, _ in rescheduleExtendedFastIfActive() }
        .onChange(of: extendedFastStartDate) { _, _ in rescheduleExtendedFastIfActive() }
        .onChange(of: extendedFastMorningHour) { _, _ in rescheduleExtendedFastIfActive() }
        .onChange(of: extendedFastMorningMinute) { _, _ in rescheduleExtendedFastIfActive() }
        .onChange(of: extendedFastEveningHour) { _, _ in rescheduleExtendedFastIfActive() }
        .onChange(of: extendedFastEveningMinute) { _, _ in rescheduleExtendedFastIfActive() }
    }

    // MARK: 16+8

    @ViewBuilder
    private func content168() -> some View {
        InfoCard(title: FitCycleLocalization.string("原理"), icon: "lightbulb.fill", color: Color("IntakeColor")) {
            Text(FitCycleLocalization.string("将每天的进食时间限制在 8 小时内（例如 12:00—20:00），其余 16 小时禁食。延长空腹期可以降低胰岛素水平，促进脂肪供能，同时不需要计算热量也能自然减少摄入。"))
        }

        InfoCard(title: FitCycleLocalization.string("适用人群"), icon: "person.fill.checkmark", color: .green) {
            BulletList(items: [
                FitCycleLocalization.string("有稳定进食习惯的健康成年人"),
                FitCycleLocalization.string("希望简单降低总热量摄入者"),
                FitCycleLocalization.string("日常作息规律，适合固定进食窗口者"),
            ])
        }

        InfoCard(title: FitCycleLocalization.string("不适用人群"), icon: "person.fill.xmark", color: .red) {
            BulletList(items: [
                FitCycleLocalization.string("孕期、哺乳期女性"),
                FitCycleLocalization.string("1型糖尿病或需要规律用药控制血糖者"),
                FitCycleLocalization.string("有饮食障碍史（厌食、暴食）"),
                FitCycleLocalization.string("18 岁以下未成年人"),
            ])
        }

        InfoCard(title: FitCycleLocalization.string("入门建议"), icon: "star.fill", color: Color("BurnColor")) {
            BulletList(items: [
                FitCycleLocalization.string("从 12 小时进食窗口开始，逐步缩短至 8 小时"),
                FitCycleLocalization.string("禁食期间多喝水、无糖茶或黑咖啡"),
                FitCycleLocalization.string("进食窗口内保证蛋白质摄入，避免营养失衡"),
            ])
        }

        RemindersShortcutCard()
    }

    // MARK: 20+4

    @ViewBuilder
    private func content204() -> some View {
        InfoCard(title: FitCycleLocalization.string("原理"), icon: "lightbulb.fill", color: Color("BurnColor")) {
            Text(FitCycleLocalization.string("进食窗口缩短至 4 小时（例如 14:00—18:00），禁食期延长至 20 小时。比 16+8 的热量限制效果更显著，适合对断食已有一定适应的人群。"))
        }

        InfoCard(title: FitCycleLocalization.string("适用人群"), icon: "person.fill.checkmark", color: .green) {
            BulletList(items: [
                FitCycleLocalization.string("有 6 个月以上 16+8 执行经验"),
                FitCycleLocalization.string("身体对 16+8 已无明显不适反应"),
                FitCycleLocalization.string("希望进一步提升减脂效果者"),
            ])
        }

        InfoCard(title: FitCycleLocalization.string("不适用人群"), icon: "person.fill.xmark", color: .red) {
            BulletList(items: [
                FitCycleLocalization.string("与 16+8 禁忌人群相同"),
                FitCycleLocalization.string("初次尝试断食者（建议先从 16+8 开始）"),
                FitCycleLocalization.string("体重基数较低或 BMI < 20 者"),
            ])
        }

        InfoCard(title: FitCycleLocalization.string("注意事项"), icon: "exclamationmark.circle.fill", color: .orange) {
            BulletList(items: [
                FitCycleLocalization.string("4 小时内需摄入当天所需的全部营养"),
                FitCycleLocalization.string("蛋白质、脂肪、蔬菜不可缺少"),
                FitCycleLocalization.string("运动安排尽量放在进食窗口结束前"),
                FitCycleLocalization.string("出现头晕、心跳加速等不适请立即停止"),
            ])
        }

        RemindersShortcutCard()
    }

    // MARK: 3日/5日断食

    @ViewBuilder
    private func contentExtended() -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(FitCycleLocalization.string("重要风险提示"), systemImage: "exclamationmark.triangle.fill")
                .font(.headline)
                .foregroundStyle(.orange)
            Text(FitCycleLocalization.string("多日断食存在电解质紊乱、低血糖、脱水、心悸、暴食反弹和肌肉流失等风险。FitCycle 只提供短期安全提醒，不提供医疗监督、诊断或治疗建议。"))
                .font(.subheadline)
        }
        .padding(FitCycleLayout.cardPadding)
        .background(Color.orange.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: FitCycleLayout.insetPanelRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: FitCycleLayout.insetPanelRadius, style: .continuous)
                .stroke(Color.orange.opacity(0.4), lineWidth: 1)
        )

        InfoCard(title: FitCycleLocalization.string("开始前必须确认"), icon: "checklist.checked", color: .orange) {
            BulletList(items: [
                FitCycleLocalization.string("已咨询医生，或明确知道自己没有相关禁忌"),
                FitCycleLocalization.string("不是孕期、哺乳期、未成年人或 BMI 偏低人群"),
                FitCycleLocalization.string("没有糖尿病、低血糖、痛风、肾病、进食障碍史"),
                FitCycleLocalization.string("过程中一旦头晕、心悸、手抖、意识模糊或明显虚弱，立即停止"),
            ])
        }

        extendedFastExperienceCard

        InfoCard(title: FitCycleLocalization.string("3日轻断食原理"), icon: "info.circle.fill", color: .secondary) {
            Text(FitCycleLocalization.string("连续 3 天摄入极低热量或完全断食。短期体重下降很快，但大多来自水分与糖原变化，真实脂肪消耗有限，恢复进食后常出现回升。"))
        }

        InfoCard(title: FitCycleLocalization.string("5日断食 (FMD)"), icon: "info.circle.fill", color: .secondary) {
            Text(FitCycleLocalization.string("模拟断食饮食法（Fasting-Mimicking Diet）通常是在 5 天内按特定热量和三大营养素比例进食，目标是模拟断食状态。它不是随意少吃 5 天，仍应在专业指导下进行。"))
        }

        InfoCard(title: FitCycleLocalization.string("科学证据现状"), icon: "chart.bar.doc.horizontal.fill", color: .blue) {
            BulletList(items: [
                FitCycleLocalization.string("短期减重效果显著，但维持性差"),
                FitCycleLocalization.string("对代谢健康指标有短期改善作用"),
                FitCycleLocalization.string("长期效果不优于持续热量限制"),
                FitCycleLocalization.string("可能增加肌肉流失风险，不利于体型维持"),
            ])
        }

        Text(FitCycleLocalization.string("建议把它视为一次风险较高的短期体验，而不是常规减脂策略。FitCycle 的默认计划仍以安全热量缺口、饮食记录和运动消耗为核心。"))
            .font(.footnote)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 4)
    }

    private var extendedFastExperienceCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(FitCycleLocalization.string("短期体验提醒"), systemImage: "bell.badge.fill")
                .font(.headline)
                .foregroundStyle(.orange)

            if extendedFastEnabled {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(Color("IntakeColor"))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(String(format: FitCycleLocalization.string("已开启 %@ 安全提醒"), extendedFastModeTitle))
                            .font(.subheadline.weight(.semibold))
                        Text(extendedFastActiveDescription)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color("IntakeColor").opacity(0.10))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else {
                Text(FitCycleLocalization.string("开启后仅安排本次体验期间的早晚安全确认和结束后的恢复进食提醒，不会循环创建长期断食计划。"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Picker(FitCycleLocalization.string("体验类型"), selection: $extendedFastMode) {
                Text(FitCycleLocalization.string("3日")).tag("3_day")
                Text(FitCycleLocalization.string("5日 FMD")).tag("5_day_fmd")
            }
            .pickerStyle(.segmented)

            DatePicker(FitCycleLocalization.string("开始日期"), selection: extendedFastStartDateBinding, in: Date()..., displayedComponents: .date)
                .font(.subheadline)

            Divider()

            timePickerRow(FitCycleLocalization.string("早间安全确认"), hour: $extendedFastMorningHour, minute: $extendedFastMorningMinute)
            timePickerRow(FitCycleLocalization.string("晚间身体复盘"), hour: $extendedFastEveningHour, minute: $extendedFastEveningMinute)

            Text(FitCycleLocalization.string("提醒内容会反复提示停止信号：头晕、心悸、低血糖感、意识模糊、明显乏力或其他异常。"))
                .font(.footnote)
                .foregroundStyle(.secondary)

            if extendedFastEnabled {
                Button(role: .destructive) {
                    showExtendedFastStopConfirm = true
                } label: {
                    Label(FitCycleLocalization.string("停止本次体验提醒"), systemImage: "xmark.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            } else {
                Button {
                    showExtendedFastStartConfirm = true
                } label: {
                    Label(FitCycleLocalization.string("我已了解风险，开启本次提醒"), systemImage: "exclamationmark.shield.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .fitCycleCard()
    }

    // MARK: 放纵日

    @ViewBuilder
    private func contentCheatDay() -> some View {
        InfoCard(title: FitCycleLocalization.string("放纵餐的作用"), icon: "lightbulb.fill", color: Color("MilestoneColor")) {
            Text(FitCycleLocalization.string("在持续热量限制期间，定期安排一次适度放宽摄入（放纵餐或放纵日），有助于维持瘦素水平、缓解心理疲惫感，从而提升长期坚持率。"))
        }

        InfoCard(title: FitCycleLocalization.string("怎么做"), icon: "checkmark.circle.fill", color: Color("IntakeColor")) {
            BulletList(items: [
                FitCycleLocalization.string("目标是「维持热量（TDEE）」，而非「无限制进食」"),
                FitCycleLocalization.string("选择营养密度较高的食物，避免超加工食品"),
                FitCycleLocalization.string("放纵日不等于放弃，第二天正常恢复计划即可"),
                FitCycleLocalization.string("建议频率：每 7 天 1 次，不超过 1 天"),
            ])
        }

        InfoCard(title: FitCycleLocalization.string("注意事项"), icon: "exclamationmark.circle.fill", color: .orange) {
            BulletList(items: [
                FitCycleLocalization.string("若周均缺口已达标，放纵日不会影响整体进度"),
                FitCycleLocalization.string("放纵日后体重短暂上升属正常（水分+糖原储存）"),
                FitCycleLocalization.string("频繁放纵会削弱缺口，建议如实记录"),
            ])
        }

        RemindersShortcutCard(highlightCheatDay: true)
    }

    private var extendedFastStartDateBinding: Binding<Date> {
        Binding(
            get: {
                if extendedFastStartDate > 0 {
                    return Date(timeIntervalSince1970: extendedFastStartDate)
                }
                return Calendar.current.startOfDay(for: Date())
            },
            set: { date in
                extendedFastStartDate = Calendar.current.startOfDay(for: date).timeIntervalSince1970
            }
        )
    }

    private var extendedFastModeTitle: String {
        extendedFastMode == "5_day_fmd" ? FitCycleLocalization.string("5日 FMD") : FitCycleLocalization.string("3日")
    }

    private var extendedFastActiveDescription: String {
        let start = FitCycleLocalization.formattedMonthDay(extendedFastStartDateBinding.wrappedValue)
        let days = extendedFastMode == "5_day_fmd" ? 5 : 3
        return String(
            format: FitCycleLocalization.string("%@ 开始，共 %lld 天；结束后会提醒逐步恢复进食。"),
            start,
            Int64(days)
        )
    }

    private func startExtendedFastExperience() {
        if extendedFastStartDate <= 0 {
            extendedFastStartDate = Calendar.current.startOfDay(for: Date()).timeIntervalSince1970
        }
        extendedFastEnabled = true
        Task {
            _ = await NotificationService.shared.requestAuthorization()
            await NotificationService.shared.scheduleAllReminders()
        }
    }

    private func stopExtendedFastExperience() {
        extendedFastEnabled = false
        Task { await NotificationService.shared.scheduleAllReminders() }
    }

    private func rescheduleExtendedFastIfActive() {
        guard extendedFastEnabled else { return }
        Task { await NotificationService.shared.scheduleAllReminders() }
    }

    private func timePickerRow(_ title: String, hour: Binding<Int>, minute: Binding<Int>) -> some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            DatePicker("", selection: timeBinding(hour: hour, minute: minute),
                       displayedComponents: .hourAndMinute)
                .labelsHidden()
        }
        .padding(.vertical, 4)
    }

    private func timeBinding(hour: Binding<Int>, minute: Binding<Int>) -> Binding<Date> {
        Binding(
            get: {
                var comps = DateComponents()
                comps.hour = hour.wrappedValue
                comps.minute = minute.wrappedValue
                return Calendar.current.date(from: comps) ?? Date()
            },
            set: { date in
                let comps = Calendar.current.dateComponents([.hour, .minute], from: date)
                hour.wrappedValue = comps.hour ?? 0
                minute.wrappedValue = comps.minute ?? 0
            }
        )
    }
}

// MARK: - Reusable sub-views

private struct InfoCard<Content: View>: View {
    let title: String
    let icon: String
    let color: Color
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: icon)
                .font(.headline)
                .foregroundStyle(color)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(FitCycleLayout.compactCardPadding)
        .fitCycleCard()
    }
}

private struct BulletList: View {
    let items: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(items, id: \.self) { item in
                HStack(alignment: .top, spacing: 8) {
                    Text("•").foregroundStyle(.secondary)
                    Text(item).fixedSize(horizontal: false, vertical: true)
                }
                .font(.subheadline)
            }
        }
    }
}

private struct RemindersShortcutCard: View {
    var highlightCheatDay = false

    var body: some View {
        NavigationLink(destination: RemindersSettingsView()) {
            HStack {
                Image(systemName: "bell.badge.fill")
                    .foregroundStyle(Color.accentColor)
                Text(highlightCheatDay ? FitCycleLocalization.string("在提醒设置中开启放纵日提醒") : FitCycleLocalization.string("在提醒设置中配置断食提醒"))
                    .font(.subheadline.weight(.medium))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .fitCycleCard()
        }
        .buttonStyle(.plain)
    }
}
