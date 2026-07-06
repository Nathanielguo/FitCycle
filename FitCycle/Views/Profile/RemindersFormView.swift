import SwiftUI

// Shared reminder form used in both Onboarding step 6 and RemindersSettingsView.
// All state is persisted directly in UserDefaults via @AppStorage.
struct RemindersFormView: View {

    // Morning weigh-in
    @AppStorage("reminder_morningEnabled") private var morningEnabled = true
    @AppStorage("reminder_morningHour")    private var morningHour    = 7
    @AppStorage("reminder_morningMinute")  private var morningMinute  = 0

    // Meals
    @AppStorage("reminder_breakfastEnabled") private var breakfastEnabled = true
    @AppStorage("reminder_breakfastHour")    private var breakfastHour    = 8
    @AppStorage("reminder_breakfastMinute")  private var breakfastMinute  = 0

    @AppStorage("reminder_lunchEnabled") private var lunchEnabled = true
    @AppStorage("reminder_lunchHour")    private var lunchHour    = 12
    @AppStorage("reminder_lunchMinute")  private var lunchMinute  = 30

    @AppStorage("reminder_dinnerEnabled") private var dinnerEnabled = true
    @AppStorage("reminder_dinnerHour")    private var dinnerHour    = 19
    @AppStorage("reminder_dinnerMinute")  private var dinnerMinute  = 0

    // Evening log reminder
    @AppStorage("reminder_eveningEnabled") private var eveningEnabled = false
    @AppStorage("reminder_eveningHour")    private var eveningHour    = 21
    @AppStorage("reminder_eveningMinute")  private var eveningMinute  = 30

    // Water
    @AppStorage("reminder_waterEnabled") private var waterEnabled = false
    @AppStorage("reminder_waterStartHour") private var waterStartHour = 9
    @AppStorage("reminder_waterStartMinute") private var waterStartMinute = 0
    @AppStorage("reminder_waterEndHour") private var waterEndHour = 21
    @AppStorage("reminder_waterEndMinute") private var waterEndMinute = 0
    @AppStorage("reminder_waterIntervalMinutes") private var waterIntervalMinutes = 120

    // IF
    @AppStorage("reminder_ifEnabled")     private var ifEnabled    = false
    @AppStorage("reminder_ifMode")        private var ifMode       = "16_8"
    @AppStorage("reminder_ifStartHour")   private var ifStartHour   = 12
    @AppStorage("reminder_ifStartMinute") private var ifStartMinute = 0
    @AppStorage("reminder_ifEndHour")     private var ifEndHour     = 20
    @AppStorage("reminder_ifEndMinute")   private var ifEndMinute   = 0

    // Multi-day fasting safety reminders are enabled only from the diet method detail page.
    @AppStorage("reminder_extendedFastEnabled") private var extendedFastEnabled = false
    @AppStorage("reminder_extendedFastMode") private var extendedFastMode = "3_day"
    @AppStorage("reminder_extendedFastStartDate") private var extendedFastStartDate = 0.0
    @AppStorage("reminder_extendedFastMorningHour") private var extendedFastMorningHour = 9
    @AppStorage("reminder_extendedFastMorningMinute") private var extendedFastMorningMinute = 0
    @AppStorage("reminder_extendedFastEveningHour") private var extendedFastEveningHour = 20
    @AppStorage("reminder_extendedFastEveningMinute") private var extendedFastEveningMinute = 30

    // Cheat day
    @AppStorage("reminder_cheatDayEnabled") private var cheatDayEnabled = false
    @AppStorage("reminder_cheatDayWeekday") private var cheatDayWeekday = 7
    @AppStorage("reminder_cheatDayHour")    private var cheatDayHour    = 10
    @AppStorage("reminder_cheatDayMinute")  private var cheatDayMinute  = 0

    var body: some View {
        VStack(spacing: FitCycleLayout.cardVerticalSpacing) {
            reminderRow(
                icon: "scalemass.fill", title: FitCycleLocalization.string("晨间称重提醒"),
                enabled: $morningEnabled, hour: $morningHour, minute: $morningMinute
            )
            reminderRow(icon: "sun.horizon.fill", title: FitCycleLocalization.string("早餐提醒"),     enabled: $breakfastEnabled, hour: $breakfastHour, minute: $breakfastMinute)
            reminderRow(icon: "sun.max.fill",     title: FitCycleLocalization.string("午餐提醒"),     enabled: $lunchEnabled,     hour: $lunchHour,     minute: $lunchMinute)
            reminderRow(icon: "moon.fill",        title: FitCycleLocalization.string("晚餐提醒"),     enabled: $dinnerEnabled,    hour: $dinnerHour,    minute: $dinnerMinute)
            reminderRow(icon: "bell.fill",        title: FitCycleLocalization.string("每日记录补漏"), enabled: $eveningEnabled,   hour: $eveningHour,   minute: $eveningMinute)
            waterReminderCard

            reminderCard(icon: "clock.fill", title: FitCycleLocalization.string("轻断食窗口提醒"), enabled: $ifEnabled) {
                if ifEnabled {
                    Picker(FitCycleLocalization.string("模式"), selection: Binding(
                        get: { ifMode },
                        set: { newMode in
                            ifMode = newMode
                            if newMode == "16_8" {
                                ifStartHour = 12; ifStartMinute = 0
                                ifEndHour   = 20; ifEndMinute   = 0
                            } else {
                                ifStartHour = 14; ifStartMinute = 0
                                ifEndHour   = 18; ifEndMinute   = 0
                            }
                        }
                    )) {
                        Text(FitCycleLocalization.string("16+8 轻断食")).tag("16_8")
                        Text(FitCycleLocalization.string("20+4 进阶断食")).tag("20_4")
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, FitCycleLayout.compactCardPadding)
                    .padding(.vertical, 8)

                    timePickerRow(FitCycleLocalization.string("进食开始"), hour: $ifStartHour, minute: $ifStartMinute)
                    timePickerRow(FitCycleLocalization.string("进食结束"), hour: $ifEndHour, minute: $ifEndMinute)
                }
            }

            if extendedFastEnabled {
                extendedFastReminderCard
            }

            reminderCard(icon: "party.popper.fill", title: FitCycleLocalization.string("放纵日"), enabled: $cheatDayEnabled) {
                if cheatDayEnabled {
                    Picker(FitCycleLocalization.string("星期"), selection: $cheatDayWeekday) {
                        ForEach(1...7, id: \.self) { wd in
                            Text(weekdayName(wd)).tag(wd)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(height: 100)
                    .padding(.horizontal, FitCycleLayout.compactCardPadding)

                    timePickerRow(FitCycleLocalization.string("提醒时间"), hour: $cheatDayHour, minute: $cheatDayMinute)
                }
            }
        }
    }

    // MARK: - Helpers

    /// Expandable reminder row: top toggle row + time picker when enabled.
    private func reminderRow(icon: String, title: String, enabled: Binding<Bool>, hour: Binding<Int>, minute: Binding<Int>) -> some View {
        reminderCard(icon: icon, title: title, enabled: enabled) {
            if enabled.wrappedValue {
                timePickerRow(FitCycleLocalization.string("提醒时间"), hour: hour, minute: minute)
            }
        }
    }

    private var waterReminderCard: some View {
        reminderCard(icon: "drop.fill", title: FitCycleLocalization.string("饮水提醒"), enabled: $waterEnabled) {
            if waterEnabled {
                timePickerRow(FitCycleLocalization.string("开始时间"), hour: $waterStartHour, minute: $waterStartMinute)
                timePickerRow(FitCycleLocalization.string("结束时间"), hour: $waterEndHour, minute: $waterEndMinute)

                Divider().padding(.leading)
                HStack {
                    Text(FitCycleLocalization.string("提醒间隔"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Picker(FitCycleLocalization.string("提醒间隔"), selection: $waterIntervalMinutes) {
                        Text(FitCycleLocalization.string("每小时")).tag(60)
                        Text(FitCycleLocalization.string("每 90 分钟")).tag(90)
                        Text(FitCycleLocalization.string("每 2 小时")).tag(120)
                        Text(FitCycleLocalization.string("每 3 小时")).tag(180)
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                }
                .padding(.horizontal, FitCycleLayout.compactCardPadding)
                .padding(.vertical, 10)

                Divider().padding(.leading)
                Text(FitCycleLocalization.string("会在设定时间段内循环提醒你补水。"))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, FitCycleLayout.compactCardPadding)
                    .padding(.vertical, 10)
            }
        }
    }

    private var extendedFastReminderCard: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                VStack(alignment: .leading, spacing: 4) {
                    Text(FitCycleLocalization.string("多日断食安全提醒"))
                        .font(.subheadline.weight(.medium))
                    Text(String(format: FitCycleLocalization.string("仅为本次 %@ 体验安排提醒"), extendedFastModeTitle))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(FitCycleLayout.compactCardPadding)

            Divider().padding(.leading)

            Picker(FitCycleLocalization.string("体验类型"), selection: $extendedFastMode) {
                Text(FitCycleLocalization.string("3日")).tag("3_day")
                Text(FitCycleLocalization.string("5日 FMD")).tag("5_day_fmd")
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, FitCycleLayout.compactCardPadding)
            .padding(.vertical, 10)

            HStack {
                Text(FitCycleLocalization.string("开始日期"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                DatePicker("", selection: extendedFastStartDateBinding, in: Date()..., displayedComponents: .date)
                    .labelsHidden()
            }
            .padding(.horizontal, FitCycleLayout.compactCardPadding)
            .padding(.vertical, 10)

            Divider().padding(.leading)
            timePickerRow(FitCycleLocalization.string("早间安全确认"), hour: $extendedFastMorningHour, minute: $extendedFastMorningMinute)
            timePickerRow(FitCycleLocalization.string("晚间身体复盘"), hour: $extendedFastEveningHour, minute: $extendedFastEveningMinute)

            Divider().padding(.leading)
            VStack(alignment: .leading, spacing: 10) {
                Text(FitCycleLocalization.string("提醒会包含停止信号提示：头晕、心悸、低血糖感、意识模糊或明显虚弱时不要硬撑。"))
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Button(role: .destructive) {
                    extendedFastEnabled = false
                    Task { await NotificationService.shared.scheduleAllReminders() }
                } label: {
                    Label(FitCycleLocalization.string("停止本次体验提醒"), systemImage: "xmark.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            .padding(FitCycleLayout.compactCardPadding)
        }
        .fitCycleCard()
    }

    @ViewBuilder
    private func reminderCard<Content: View>(
        icon: String,
        title: String,
        enabled: Binding<Bool>,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(spacing: 0) {
            HStack {
                Label(title, systemImage: icon)
                    .font(.subheadline.weight(.medium))
                Spacer()
                Toggle("", isOn: enabled).labelsHidden()
            }
            .padding(FitCycleLayout.compactCardPadding)

            if enabled.wrappedValue {
                Divider().padding(.leading)
                content()
            }
        }
        .fitCycleCard()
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
        .padding(.horizontal, FitCycleLayout.compactCardPadding)
        .padding(.vertical, 10)
    }

    /// Converts separate hour/minute Int bindings into a Date binding for DatePicker.
    private func timeBinding(hour: Binding<Int>, minute: Binding<Int>) -> Binding<Date> {
        Binding(
            get: {
                var comps = DateComponents()
                comps.hour   = hour.wrappedValue
                comps.minute = minute.wrappedValue
                return Calendar.current.date(from: comps) ?? Date()
            },
            set: { date in
                let comps      = Calendar.current.dateComponents([.hour, .minute], from: date)
                hour.wrappedValue   = comps.hour   ?? 0
                minute.wrappedValue = comps.minute ?? 0
            }
        )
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

    private func weekdayName(_ n: Int) -> String {
        [
            FitCycleLocalization.string("周一"),
            FitCycleLocalization.string("周二"),
            FitCycleLocalization.string("周三"),
            FitCycleLocalization.string("周四"),
            FitCycleLocalization.string("周五"),
            FitCycleLocalization.string("周六"),
            FitCycleLocalization.string("周日")
        ][max(0, min(n - 1, 6))]
    }
}
