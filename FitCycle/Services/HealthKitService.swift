import HealthKit
import Foundation

// MARK: - Supporting Types

struct HKWorkoutSummary {
    let uuid: UUID
    let workoutType: String
    let startDate: Date
    let durationMinutes: Double
    let kcal: Double
}

struct SleepSummary {
    let totalHours: Double
    let bedTime: Date?
    let wakeTime: Date?
}

// MARK: - Protocol

protocol HealthKitServiceProtocol {
    func isHealthDataAvailable() -> Bool
    func requestAuthorization() async throws
    func fetchLatestWeight() async -> Double?
    func fetchLatestBodyFatPercentage() async -> Double?
    func fetchTodayActiveEnergy() async -> Double?
    func fetchTodayRestingEnergy() async -> Double?
    func fetchTodaySteps() async -> Double?
    func fetchWorkouts(from startDate: Date, to endDate: Date) async -> [HKWorkoutSummary]
    func fetchLastNightSleep() async -> SleepSummary?
    func fetchLatestRestingHeartRate() async -> Double?
    func fetchLatestHRV() async -> Double?
    func fetchLatestVO2Max() async -> Double?
    func writeWeight(_ kg: Double, date: Date) async throws
    func writeDietaryEnergy(_ kcal: Double, date: Date) async throws
    func writeFoodNutrition(kcal: Double, protein: Double, carbs: Double, fat: Double, date: Date) async throws
    func writeWater(_ liters: Double, date: Date) async throws
}

// MARK: - Implementation

final class HealthKitService: HealthKitServiceProtocol {
    static let shared = HealthKitService()
    private let store = HKHealthStore()

    private init() {}

    func isHealthDataAvailable() -> Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    // MARK: - Authorization

    func requestAuthorization() async throws {
        guard isHealthDataAvailable() else { return }
        try await store.requestAuthorization(toShare: shareTypes, read: readTypes)
    }

    private var shareTypes: Set<HKSampleType> {
        Set([
            HKObjectType.quantityType(forIdentifier: .bodyMass),
            HKObjectType.quantityType(forIdentifier: .dietaryEnergyConsumed),
            HKObjectType.quantityType(forIdentifier: .dietaryProtein),
            HKObjectType.quantityType(forIdentifier: .dietaryCarbohydrates),
            HKObjectType.quantityType(forIdentifier: .dietaryFatTotal),
            HKObjectType.quantityType(forIdentifier: .dietaryWater)
        ].compactMap { $0 })
    }

    private var readTypes: Set<HKObjectType> {
        let quantityIds: [HKQuantityTypeIdentifier] = [
            .bodyMass, .bodyFatPercentage, .activeEnergyBurned, .basalEnergyBurned,
            .stepCount, .restingHeartRate, .heartRateVariabilitySDNN, .vo2Max,
            .dietaryEnergyConsumed
        ]
        var types: Set<HKObjectType> = Set(quantityIds.compactMap { HKObjectType.quantityType(forIdentifier: $0) })
        if let sleep = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) { types.insert(sleep) }
        types.insert(HKObjectType.workoutType())
        return types
    }

    // MARK: - Quantity Reads

    func fetchLatestWeight() async -> Double? {
        await fetchLatestQuantity(type: .bodyMass, unit: .gramUnit(with: .kilo))
    }

    func fetchLatestBodyFatPercentage() async -> Double? {
        // HKUnit.percent() returns 0.0–1.0 fraction; multiply by 100 for display %
        guard let raw = await fetchLatestQuantity(type: .bodyFatPercentage, unit: .percent()) else { return nil }
        return raw * 100
    }

    func fetchTodayActiveEnergy() async -> Double? {
        await fetchTodaySum(type: .activeEnergyBurned, unit: .kilocalorie())
    }

    func fetchTodayRestingEnergy() async -> Double? {
        await fetchTodaySum(type: .basalEnergyBurned, unit: .kilocalorie())
    }

    func fetchTodaySteps() async -> Double? {
        await fetchTodaySum(type: .stepCount, unit: .count())
    }

    func fetchLatestRestingHeartRate() async -> Double? {
        await fetchLatestQuantity(type: .restingHeartRate, unit: HKUnit.count().unitDivided(by: .minute()))
    }

    func fetchLatestHRV() async -> Double? {
        await fetchLatestQuantity(type: .heartRateVariabilitySDNN, unit: .secondUnit(with: .milli))
    }

    func fetchLatestVO2Max() async -> Double? {
        let unit = HKUnit.literUnit(with: .milli)
            .unitDivided(by: HKUnit.gramUnit(with: .kilo).unitMultiplied(by: .minute()))
        return await fetchLatestQuantity(type: .vo2Max, unit: unit)
    }

    // MARK: - Workouts

    func fetchWorkouts(from startDate: Date, to endDate: Date) async -> [HKWorkoutSummary] {
        guard isHealthDataAvailable() else { return [] }
        return await withCheckedContinuation { continuation in
            let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: .strictStartDate)
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)
            let query = HKSampleQuery(
                sampleType: .workoutType(),
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: [sort]
            ) { _, samples, _ in
                let summaries = (samples as? [HKWorkout] ?? []).map { workout -> HKWorkoutSummary in
                    let energyType = HKQuantityType(.activeEnergyBurned)
                    let kcal = workout.statistics(for: energyType)?.sumQuantity()?.doubleValue(for: .kilocalorie()) ?? 0
                    return HKWorkoutSummary(
                        uuid: workout.uuid,
                        workoutType: workout.workoutActivityType.chineseName,
                        startDate: workout.startDate,
                        durationMinutes: workout.duration / 60,
                        kcal: kcal
                    )
                }
                continuation.resume(returning: summaries)
            }
            store.execute(query)
        }
    }

    // MARK: - Sleep

    func fetchLastNightSleep() async -> SleepSummary? {
        guard isHealthDataAvailable(),
              let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else { return nil }

        let cal = Calendar.current
        let today = Date()
        // Tight overnight window: yesterday 6pm → today noon. Avoids multi-day accumulation.
        let yesterday = cal.date(byAdding: .day, value: -1, to: today)!
        let windowStart = cal.date(bySettingHour: 18, minute: 0, second: 0, of: yesterday) ?? cal.startOfDay(for: yesterday)
        let windowEnd   = min(today, cal.date(bySettingHour: 12, minute: 0, second: 0, of: today) ?? today)

        return await withCheckedContinuation { continuation in
            let predicate = HKQuery.predicateForSamples(withStart: windowStart, end: windowEnd, options: .strictStartDate)
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)
            let query = HKSampleQuery(
                sampleType: sleepType,
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: [sort]
            ) { _, samples, _ in
                guard let samples = samples as? [HKCategorySample], !samples.isEmpty else {
                    continuation.resume(returning: nil)
                    return
                }
                let asleepValues: Set<Int> = [
                    HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue,
                    HKCategoryValueSleepAnalysis.asleepCore.rawValue,
                    HKCategoryValueSleepAnalysis.asleepDeep.rawValue,
                    HKCategoryValueSleepAnalysis.asleepREM.rawValue
                ]
                let asleep = samples.filter { asleepValues.contains($0.value) }
                guard !asleep.isEmpty else { continuation.resume(returning: nil); return }

                // Use span (first start → last end) to avoid double-counting overlapping stages
                let bedTime  = asleep.min(by: { $0.startDate < $1.startDate })?.startDate
                let wakeTime = asleep.max(by: { $0.endDate   < $1.endDate   })?.endDate
                let spanHours: Double
                if let b = bedTime, let w = wakeTime {
                    spanHours = min(w.timeIntervalSince(b) / 3600, 14.0) // cap at 14 h
                } else {
                    spanHours = 0
                }
                continuation.resume(returning: SleepSummary(
                    totalHours: spanHours,
                    bedTime: bedTime,
                    wakeTime: wakeTime
                ))
            }
            self.store.execute(query)
        }
    }

    // MARK: - Writes

    func writeWeight(_ kg: Double, date: Date) async throws {
        guard isHealthDataAvailable(),
              let type = HKObjectType.quantityType(forIdentifier: .bodyMass) else { return }
        let sample = HKQuantitySample(
            type: type,
            quantity: HKQuantity(unit: .gramUnit(with: .kilo), doubleValue: kg),
            start: date, end: date
        )
        try await store.save(sample)
    }

    func writeDietaryEnergy(_ kcal: Double, date: Date) async throws {
        guard isHealthDataAvailable(),
              let type = HKObjectType.quantityType(forIdentifier: .dietaryEnergyConsumed) else { return }
        let sample = HKQuantitySample(
            type: type,
            quantity: HKQuantity(unit: .kilocalorie(), doubleValue: kcal),
            start: date, end: date
        )
        try await store.save(sample)
    }

    func writeFoodNutrition(kcal: Double, protein: Double, carbs: Double, fat: Double, date: Date) async throws {
        guard isHealthDataAvailable() else { return }

        let nutrients: [(HKQuantityTypeIdentifier, HKUnit, Double)] = [
            (.dietaryEnergyConsumed, .kilocalorie(), kcal),
            (.dietaryProtein, .gram(), protein),
            (.dietaryCarbohydrates, .gram(), carbs),
            (.dietaryFatTotal, .gram(), fat)
        ]

        for nutrient in nutrients where nutrient.2 > 0 {
            guard let type = HKObjectType.quantityType(forIdentifier: nutrient.0) else { continue }
            let sample = HKQuantitySample(
                type: type,
                quantity: HKQuantity(unit: nutrient.1, doubleValue: nutrient.2),
                start: date,
                end: date
            )
            try await store.save(sample)
        }
    }

    func writeWater(_ liters: Double, date: Date) async throws {
        guard isHealthDataAvailable(),
              let type = HKObjectType.quantityType(forIdentifier: .dietaryWater) else { return }
        let sample = HKQuantitySample(
            type: type,
            quantity: HKQuantity(unit: .liter(), doubleValue: liters),
            start: date, end: date
        )
        try await store.save(sample)
    }

    // MARK: - Historical Daily Sums

    /// Returns a [dayStart → kcal] dictionary for the given energy type over the date range.
    /// Uses HKStatisticsCollectionQuery so one call covers the full range efficiently.
    func fetchDailySums(type: HKQuantityTypeIdentifier, unit: HKUnit, startDate: Date, endDate: Date) async -> [Date: Double] {
        guard isHealthDataAvailable(),
              let quantityType = HKQuantityType.quantityType(forIdentifier: type) else { return [:] }
        return await withCheckedContinuation { continuation in
            let cal = Calendar.current
            let anchorDate = cal.startOfDay(for: startDate)
            let interval = DateComponents(day: 1)
            let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: .strictStartDate)
            let query = HKStatisticsCollectionQuery(
                quantityType: quantityType,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum,
                anchorDate: anchorDate,
                intervalComponents: interval
            )
            query.initialResultsHandler = { _, collection, _ in
                var dict: [Date: Double] = [:]
                collection?.enumerateStatistics(from: startDate, to: endDate) { stats, _ in
                    if let sum = stats.sumQuantity()?.doubleValue(for: unit), sum > 0 {
                        dict[cal.startOfDay(for: stats.startDate)] = sum
                    }
                }
                continuation.resume(returning: dict)
            }
            self.store.execute(query)
        }
    }

    // MARK: - Private Query Helpers

    private func fetchLatestQuantity(type identifier: HKQuantityTypeIdentifier, unit: HKUnit) async -> Double? {
        guard isHealthDataAvailable(),
              let quantityType = HKObjectType.quantityType(forIdentifier: identifier) else { return nil }
        return await withCheckedContinuation { continuation in
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)
            let query = HKSampleQuery(sampleType: quantityType, predicate: nil, limit: 1, sortDescriptors: [sort]) { _, samples, _ in
                let value = (samples?.first as? HKQuantitySample)?.quantity.doubleValue(for: unit)
                continuation.resume(returning: value)
            }
            self.store.execute(query)
        }
    }

    private func fetchTodaySum(type identifier: HKQuantityTypeIdentifier, unit: HKUnit) async -> Double? {
        guard isHealthDataAvailable(),
              let quantityType = HKObjectType.quantityType(forIdentifier: identifier) else { return nil }
        let start = Calendar.current.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date(), options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(
                quantityType: quantityType,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum
            ) { _, stats, _ in
                continuation.resume(returning: stats?.sumQuantity()?.doubleValue(for: unit))
            }
            self.store.execute(query)
        }
    }
}

// MARK: - Workout Type Mapping

private extension HKWorkoutActivityType {
    var chineseName: String {
        switch self {
        case .running:                         return FitCycleLocalization.string("跑步")
        case .walking:                         return FitCycleLocalization.string("步行")
        case .cycling:                         return FitCycleLocalization.string("骑行")
        case .swimming:                        return FitCycleLocalization.string("游泳")
        case .traditionalStrengthTraining:     return FitCycleLocalization.string("力量训练")
        case .functionalStrengthTraining:      return FitCycleLocalization.string("功能性训练")
        case .yoga:                            return FitCycleLocalization.string("瑜伽")
        case .highIntensityIntervalTraining:   return "HIIT"
        case .basketball:                      return FitCycleLocalization.string("篮球")
        case .soccer:                          return FitCycleLocalization.string("足球")
        case .tennis:                          return FitCycleLocalization.string("网球")
        case .badminton:                       return FitCycleLocalization.string("羽毛球")
        case .tableTennis:                     return FitCycleLocalization.string("乒乓球")
        case .volleyball:                      return FitCycleLocalization.string("排球")
        case .dance:                           return FitCycleLocalization.string("舞蹈")
        case .hiking:                          return FitCycleLocalization.string("登山")
        case .rowing:                          return FitCycleLocalization.string("划船")
        case .elliptical:                      return FitCycleLocalization.string("椭圆机")
        case .stairClimbing:                   return FitCycleLocalization.string("爬楼梯")
        case .jumpRope:                        return FitCycleLocalization.string("跳绳")
        case .downhillSkiing:                  return FitCycleLocalization.string("滑雪")
        case .snowboarding:                    return FitCycleLocalization.string("单板滑雪")
        case .climbing:                        return FitCycleLocalization.string("攀岩")
        case .golf:                            return FitCycleLocalization.string("高尔夫")
        case .boxing:                          return FitCycleLocalization.string("拳击")
        case .pilates:                         return FitCycleLocalization.string("普拉提")
        case .mindAndBody:                     return FitCycleLocalization.string("身心训练")
        case .flexibility:                     return FitCycleLocalization.string("拉伸")
        case .crossTraining:                   return FitCycleLocalization.string("综合训练")
        case .mixedCardio:                     return FitCycleLocalization.string("混合有氧")
        case .coreTraining:                    return FitCycleLocalization.string("核心训练")
        case .barre:                           return FitCycleLocalization.string("芭蕾")
        case .cricket:                         return FitCycleLocalization.string("板球")
        case .rugby:                           return FitCycleLocalization.string("橄榄球")
        case .skatingSports:                   return FitCycleLocalization.string("滑冰")
        case .socialDance:                     return FitCycleLocalization.string("社交舞蹈")
        default:                               return FitCycleLocalization.string("其他运动")
        }
    }
}
