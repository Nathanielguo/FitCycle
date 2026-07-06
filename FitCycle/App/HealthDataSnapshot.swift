import Foundation
import HealthKit

enum BurnDataQuality: Equatable {
    case liveMeasured
    case partialMeasured
    case historyMeasured
    case estimated

    var labelKey: String {
        switch self {
        case .liveMeasured: return "burnData.liveMeasured.label"
        case .partialMeasured: return "burnData.partialMeasured.label"
        case .historyMeasured: return "burnData.historyMeasured.label"
        case .estimated: return "burnData.estimated.label"
        }
    }

    var messageKey: String {
        switch self {
        case .liveMeasured: return "burnData.liveMeasured.message"
        case .partialMeasured: return "burnData.partialMeasured.message"
        case .historyMeasured: return "burnData.historyMeasured.message"
        case .estimated: return "burnData.estimated.message"
        }
    }

    var systemImage: String {
        switch self {
        case .liveMeasured: return "applewatch.radiowaves.left.and.right"
        case .partialMeasured: return "waveform.path.ecg.rectangle"
        case .historyMeasured: return "calendar.badge.clock"
        case .estimated: return "function"
        }
    }
}

struct BurnDisplayValue: Equatable {
    let kcal: Double
    let quality: BurnDataQuality
}

/// Holds the latest health values fetched from HealthKit.
/// Injected via SwiftUI environment; dashboard reads directly from here.
@Observable
final class HealthDataSnapshot {
    static let liveRefreshIntervalSeconds: Duration = .seconds(60)

    var todayActiveKcal: Double?
    var todayRestingKcal: Double?
    var todaySteps: Double?
    var latestWeightKg: Double?
    var latestBodyFatPercent: Double?
    var lastNightSleep: SleepSummary?
    var latestRestingHR: Double?
    var latestHRV: Double?
    var latestVO2Max: Double?
    var lastSyncDate: Date?

    /// Per-day total burn (active + resting) from HealthKit for recent past days.
    /// Key = startOfDay; never includes today (partial accumulation excluded).
    var recentDailyBurns: [Date: Double] = [:]

    func refresh() async {
        let svc = HealthKitService.shared
        guard svc.isHealthDataAvailable() else {
            #if DEBUG
            print("[HealthKit] isHealthDataAvailable = false, skipping refresh")
            #endif
            return
        }

        let cal = Calendar.current
        let today = Date()
        let historyStart = cal.startOfDay(for: cal.date(byAdding: .day, value: -30, to: today)!)
        // Exclude today: partial accumulation would understate the full-day burn
        let yesterday = cal.startOfDay(for: cal.date(byAdding: .day, value: -1, to: today)!)

        async let active        = svc.fetchTodayActiveEnergy()
        async let resting       = svc.fetchTodayRestingEnergy()
        async let steps         = svc.fetchTodaySteps()
        async let weight        = svc.fetchLatestWeight()
        async let fat           = svc.fetchLatestBodyFatPercentage()
        async let sleep         = svc.fetchLastNightSleep()
        async let hr            = svc.fetchLatestRestingHeartRate()
        async let hrv           = svc.fetchLatestHRV()
        async let vo2           = svc.fetchLatestVO2Max()
        async let activeHist    = svc.fetchDailySums(type: .activeEnergyBurned, unit: .kilocalorie(),
                                                      startDate: historyStart, endDate: yesterday)
        async let restingHist   = svc.fetchDailySums(type: .basalEnergyBurned, unit: .kilocalorie(),
                                                      startDate: historyStart, endDate: yesterday)

        (todayActiveKcal, todayRestingKcal, todaySteps,
         latestWeightKg, latestBodyFatPercent, lastNightSleep,
         latestRestingHR, latestHRV, latestVO2Max) =
            await (active, resting, steps, weight, fat, sleep, hr, hrv, vo2)

        let (aH, rH) = await (activeHist, restingHist)
        var combined: [Date: Double] = [:]
        for (d, v) in aH  { combined[d, default: 0] += v }
        for (d, v) in rH  { combined[d, default: 0] += v }
        recentDailyBurns = combined

        lastSyncDate = Date()

        #if DEBUG
        print("""
[HealthKit] refresh @ \(Date())
  activeKcal  = \(todayActiveKcal.map { String(format: "%.1f", $0) } ?? "nil")
  restingKcal = \(todayRestingKcal.map { String(format: "%.1f", $0) } ?? "nil")
  steps       = \(todaySteps.map { String(format: "%.0f", $0) } ?? "nil")
  weightKg    = \(latestWeightKg.map { String(format: "%.2f", $0) } ?? "nil")
  bodyFat%    = \(latestBodyFatPercent.map { String(format: "%.1f", $0) } ?? "nil")
  sleep hrs   = \(lastNightSleep.map { String(format: "%.2f", $0.totalHours) } ?? "nil")
  restingHR   = \(latestRestingHR.map { String(format: "%.0f", $0) } ?? "nil")
  HRV ms      = \(latestHRV.map { String(format: "%.1f", $0) } ?? "nil")
  VO2max      = \(latestVO2Max.map { String(format: "%.1f", $0) } ?? "nil")
  dailyBurns  = \(recentDailyBurns.count) days cached
""")
        #endif
    }

    /// Display burn used by Log summary.
    ///
    /// Today shows the real current HealthKit total (active + resting) when present,
    /// matching Apple Health. Past days use measured HealthKit daily totals when sane.
    func displayTotalBurn(for date: Date, profile: UserProfile, currentWeightKg: Double) -> Double {
        displayBurnValue(for: date, profile: profile, currentWeightKg: currentWeightKg).kcal
    }

    func displayBurnValue(for date: Date, profile: UserProfile, currentWeightKg: Double) -> BurnDisplayValue {
        let estimate = estimatedFullDayBurn(profile: profile, currentWeightKg: currentWeightKg)

        if Calendar.current.isDateInToday(date), let live = currentHealthKitBurn(estimate: estimate, profile: profile, currentWeightKg: currentWeightKg) {
            return live
        }

        return measuredOrEstimatedBurn(for: date, estimate: estimate)
    }

    private var hasAnyLiveBurnSignal: Bool {
        todayActiveKcal != nil || todayRestingKcal != nil
    }

    private func currentHealthKitBurn(estimate: Double, profile: UserProfile, currentWeightKg: Double) -> BurnDisplayValue? {
        guard hasAnyLiveBurnSignal else { return nil }

        if todayActiveKcal != nil, todayRestingKcal != nil {
            return BurnDisplayValue(kcal: (todayActiveKcal ?? 0) + (todayRestingKcal ?? 0), quality: .liveMeasured)
        }

        let age = Calendar.current.dateComponents([.year], from: profile.birthDate, to: Date()).year ?? 30
        let estimatedResting = CalculationEngine().calculateBMR(
            weightKg: currentWeightKg,
            heightCm: profile.heightCm,
            age: age,
            gender: profile.gender
        )
        let activeEstimate = max(estimate - estimatedResting, 0)
        let burn = (todayRestingKcal ?? estimatedResting) + (todayActiveKcal ?? activeEstimate)
        return BurnDisplayValue(kcal: burn, quality: .partialMeasured)
    }

    private func estimatedFullDayBurn(profile: UserProfile, currentWeightKg: Double) -> Double {
        let engine = CalculationEngine()
        let age = Calendar.current.dateComponents([.year], from: profile.birthDate, to: Date()).year ?? 30
        let bmr = engine.calculateBMR(
            weightKg: currentWeightKg,
            heightCm: profile.heightCm,
            age: age,
            gender: profile.gender
        )
        return bmr * profile.activityLevel.coefficient
    }

    private func measuredOrEstimatedBurn(for date: Date, estimate: Double) -> BurnDisplayValue {
        let dayStart = Calendar.current.startOfDay(for: date)
        if let hk = recentDailyBurns[dayStart], hk > estimate * 0.3 {
            return BurnDisplayValue(kcal: hk, quality: .historyMeasured)
        }
        return BurnDisplayValue(kcal: estimate, quality: .estimated)
    }
}
