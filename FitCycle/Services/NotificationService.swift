import Foundation
import UserNotifications

final class NotificationService {
    static let shared = NotificationService()
    private init() {}

    /// Register UserDefaults defaults so the service can read preferences even before the first UI save.
    static func registerDefaults() {
        UserDefaults.standard.register(defaults: [
            "reminder_morningEnabled":  true,
            "reminder_morningHour":     7,
            "reminder_morningMinute":   0,
            "reminder_breakfastEnabled": true,
            "reminder_breakfastHour":   8,
            "reminder_breakfastMinute": 0,
            "reminder_lunchEnabled":    true,
            "reminder_lunchHour":       12,
            "reminder_lunchMinute":     30,
            "reminder_dinnerEnabled":   true,
            "reminder_dinnerHour":      19,
            "reminder_dinnerMinute":    0,
            "reminder_eveningEnabled":  false,
            "reminder_eveningHour":     21,
            "reminder_eveningMinute":   30,
            "reminder_waterEnabled":    false,
            "reminder_waterStartHour":  9,
            "reminder_waterStartMinute": 0,
            "reminder_waterEndHour":    21,
            "reminder_waterEndMinute":  0,
            "reminder_waterIntervalMinutes": 120,
            "reminder_ifEnabled":       false,
            "reminder_ifMode":          "16_8",
            "reminder_ifStartHour":     12,
            "reminder_ifStartMinute":   0,
            "reminder_ifEndHour":       20,
            "reminder_ifEndMinute":     0,
            "reminder_extendedFastEnabled": false,
            "reminder_extendedFastMode": "3_day",
            "reminder_extendedFastStartDate": 0.0,
            "reminder_extendedFastMorningHour": 9,
            "reminder_extendedFastMorningMinute": 0,
            "reminder_extendedFastEveningHour": 20,
            "reminder_extendedFastEveningMinute": 30,
            "reminder_cheatDayEnabled": false,
            "reminder_cheatDayWeekday": 7,
            "reminder_cheatDayHour":    10,
            "reminder_cheatDayMinute":  0,
        ])
    }

    func requestAuthorization() async -> Bool {
        let center = UNUserNotificationCenter.current()
        return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    /// Cancel all pending notifications, then re-schedule from current UserDefaults settings.
    func scheduleAllReminders() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized
                || settings.authorizationStatus == .provisional else { return }
        center.removeAllPendingNotificationRequests()
        scheduleFromDefaults(center: center)
    }

    func cancelAllReminders() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    // MARK: - Private

    private func scheduleFromDefaults(center: UNUserNotificationCenter) {
        let d = UserDefaults.standard

        if d.bool(forKey: "reminder_morningEnabled") {
            schedule(center: center, id: "morning_weighin",
                     title: FitCycleLocalization.string("晨间称重"),
                     body: FitCycleLocalization.string("早安！记得空腹称重哦"),
                     hour: d.integer(forKey: "reminder_morningHour"),
                     minute: d.integer(forKey: "reminder_morningMinute"))
        }
        if d.bool(forKey: "reminder_breakfastEnabled") {
            schedule(center: center, id: "meal_breakfast",
                     title: FitCycleLocalization.string("早餐提醒"),
                     body: FitCycleLocalization.string("记录早餐，坚持打卡"),
                     hour: d.integer(forKey: "reminder_breakfastHour"),
                     minute: d.integer(forKey: "reminder_breakfastMinute"))
        }
        if d.bool(forKey: "reminder_lunchEnabled") {
            schedule(center: center, id: "meal_lunch",
                     title: FitCycleLocalization.string("午餐提醒"),
                     body: FitCycleLocalization.string("记录午餐，保持节奏"),
                     hour: d.integer(forKey: "reminder_lunchHour"),
                     minute: d.integer(forKey: "reminder_lunchMinute"))
        }
        if d.bool(forKey: "reminder_dinnerEnabled") {
            schedule(center: center, id: "meal_dinner",
                     title: FitCycleLocalization.string("晚餐提醒"),
                     body: FitCycleLocalization.string("记录晚餐，继续保持"),
                     hour: d.integer(forKey: "reminder_dinnerHour"),
                     minute: d.integer(forKey: "reminder_dinnerMinute"))
        }
        if d.bool(forKey: "reminder_eveningEnabled") {
            schedule(center: center, id: "evening_log",
                     title: FitCycleLocalization.string("今日记录提醒"),
                     body: FitCycleLocalization.string("别忘了记录今天的饮食和运动哦"),
                     hour: d.integer(forKey: "reminder_eveningHour"),
                     minute: d.integer(forKey: "reminder_eveningMinute"))
        }
        if d.bool(forKey: "reminder_waterEnabled") {
            scheduleWaterReminders(center: center, defaults: d)
        }
        if d.bool(forKey: "reminder_ifEnabled") {
            schedule(center: center, id: "if_start",
                     title: FitCycleLocalization.string("进食窗口开启"),
                     body: FitCycleLocalization.string("今天可以开始进食了"),
                     hour: d.integer(forKey: "reminder_ifStartHour"),
                     minute: d.integer(forKey: "reminder_ifStartMinute"))
            schedule(center: center, id: "if_end",
                     title: FitCycleLocalization.string("进食窗口关闭"),
                     body: FitCycleLocalization.string("今天的进食窗口已结束，坚持住"),
                     hour: d.integer(forKey: "reminder_ifEndHour"),
                     minute: d.integer(forKey: "reminder_ifEndMinute"))
        }
        if d.bool(forKey: "reminder_extendedFastEnabled") {
            scheduleExtendedFastReminders(center: center, defaults: d)
        }
        if d.bool(forKey: "reminder_cheatDayEnabled") {
            // App weekday: 1=Mon…7=Sun → UNCalendar: 1=Sun, 2=Mon…7=Sat
            let appWeekday = d.integer(forKey: "reminder_cheatDayWeekday")
            let calWeekday = appWeekday == 7 ? 1 : appWeekday + 1
            scheduleWeekly(center: center, id: "cheat_day",
                           title: FitCycleLocalization.string("今天是放纵日"),
                           body: FitCycleLocalization.string("可以适度放松饮食预算哦，明天继续加油"),
                           weekday: calWeekday,
                           hour: d.integer(forKey: "reminder_cheatDayHour"),
                           minute: d.integer(forKey: "reminder_cheatDayMinute"))
        }
    }

    private func scheduleWaterReminders(center: UNUserNotificationCenter, defaults d: UserDefaults) {
        let start = minuteOfDay(
            hour: d.integer(forKey: "reminder_waterStartHour"),
            minute: d.integer(forKey: "reminder_waterStartMinute")
        )
        let end = minuteOfDay(
            hour: d.integer(forKey: "reminder_waterEndHour"),
            minute: d.integer(forKey: "reminder_waterEndMinute")
        )
        let interval = max(60, d.integer(forKey: "reminder_waterIntervalMinutes"))
        let reminderMinutes = waterReminderMinutes(start: start, end: end, interval: interval)

        for (index, minute) in reminderMinutes.enumerated() {
            schedule(center: center,
                     id: "water_\(index)",
                     title: FitCycleLocalization.string("饮水提醒"),
                     body: FitCycleLocalization.string("喝几口水，保持今天的补水节奏"),
                     hour: minute / 60,
                     minute: minute % 60)
        }
    }

    private func minuteOfDay(hour: Int, minute: Int) -> Int {
        min(max(hour, 0), 23) * 60 + min(max(minute, 0), 59)
    }

    private func waterReminderMinutes(start: Int, end: Int, interval: Int) -> [Int] {
        let dayMinutes = 24 * 60
        let normalizedEnd = end >= start ? end : end + dayMinutes
        var result: [Int] = []
        var current = start

        while current <= normalizedEnd {
            result.append(current % dayMinutes)
            current += interval
        }

        return Array(result.prefix(24))
    }

    private func scheduleExtendedFastReminders(center: UNUserNotificationCenter, defaults d: UserDefaults) {
        let startInterval = d.double(forKey: "reminder_extendedFastStartDate")
        guard startInterval > 0 else { return }

        let mode = d.string(forKey: "reminder_extendedFastMode") ?? "3_day"
        let days = mode == "5_day_fmd" ? 5 : 3
        let calendar = Calendar.current
        let startDay = calendar.startOfDay(for: Date(timeIntervalSince1970: startInterval))
        let now = Date()

        for offset in 0..<days {
            guard let day = calendar.date(byAdding: .day, value: offset, to: startDay) else { continue }
            let dayNumber = offset + 1
            let morningBody = mode == "5_day_fmd"
                ? String(format: FitCycleLocalization.string("第 %lld 天：按医生建议确认热量、饮水和不适信号；头晕心悸时停止体验。"), Int64(dayNumber))
                : String(format: FitCycleLocalization.string("第 %lld 天：先确认无头晕、心悸、低血糖等不适；不舒服就停止并求助。"), Int64(dayNumber))
            let eveningBody = String(format: FitCycleLocalization.string("第 %lld 天复盘：记录饮食和身体反应，不要为了完成天数硬撑。"), Int64(dayNumber))

            scheduleOneOffIfNeeded(center: center,
                                   id: "extended_fast_morning_\(dayNumber)",
                                   title: FitCycleLocalization.string("多日断食安全确认"),
                                   body: morningBody,
                                   date: date(on: day,
                                              hour: d.integer(forKey: "reminder_extendedFastMorningHour"),
                                              minute: d.integer(forKey: "reminder_extendedFastMorningMinute")),
                                   now: now)
            scheduleOneOffIfNeeded(center: center,
                                   id: "extended_fast_evening_\(dayNumber)",
                                   title: FitCycleLocalization.string("今日健康复盘"),
                                   body: eveningBody,
                                   date: date(on: day,
                                              hour: d.integer(forKey: "reminder_extendedFastEveningHour"),
                                              minute: d.integer(forKey: "reminder_extendedFastEveningMinute")),
                                   now: now)
        }

        if let recoveryDay = calendar.date(byAdding: .day, value: days, to: startDay) {
            scheduleOneOffIfNeeded(center: center,
                                   id: "extended_fast_recovery",
                                   title: FitCycleLocalization.string("恢复进食提醒"),
                                   body: FitCycleLocalization.string("结束后逐步恢复正常饮食，避免暴食；如有明显不适请咨询医生。"),
                                   date: date(on: recoveryDay,
                                              hour: d.integer(forKey: "reminder_extendedFastMorningHour"),
                                              minute: d.integer(forKey: "reminder_extendedFastMorningMinute")),
                                   now: now)
        }
    }

    private func date(on day: Date, hour: Int, minute: Int) -> Date {
        var components = Calendar.current.dateComponents([.year, .month, .day], from: day)
        components.hour = min(max(hour, 0), 23)
        components.minute = min(max(minute, 0), 59)
        return Calendar.current.date(from: components) ?? day
    }

    private func scheduleOneOffIfNeeded(center: UNUserNotificationCenter,
                                        id: String,
                                        title: String,
                                        body: String,
                                        date: Date,
                                        now: Date) {
        guard date > now else { return }

        let content = UNMutableNotificationContent()
        content.title = title
        content.body  = body
        content.sound = .default

        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    private func schedule(center: UNUserNotificationCenter,
                          id: String, title: String, body: String,
                          hour: Int, minute: Int) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body  = body
        content.sound = .default

        var components    = DateComponents()
        components.hour   = hour
        components.minute = minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    private func scheduleWeekly(center: UNUserNotificationCenter,
                                id: String, title: String, body: String,
                                weekday: Int, hour: Int, minute: Int) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body  = body
        content.sound = .default

        var components      = DateComponents()
        components.weekday  = weekday
        components.hour     = hour
        components.minute   = minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }
}
