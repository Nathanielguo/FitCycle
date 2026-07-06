import SwiftUI
import Charts

// MARK: - Data

private enum IntakeBurnCategory {
    case intake
    case burn

    var label: String {
        switch self {
        case .intake: return FitCycleLocalization.string("摄入")
        case .burn: return FitCycleLocalization.string("消耗")
        }
    }
}

private struct IntakeBar: Identifiable {
    let id   = UUID()
    let date: Date
    let category: IntakeBurnCategory
    let kcal: Double
}

// MARK: - View

struct IntakeBurnChartView: View {
    let foodEntries: [FoodEntry]
    let tdee:        Double        // stable fallback when no HealthKit history for a day
    var burnsByDate: [Date: Double] = [:]  // per-day HealthKit actuals (active+resting)
    let startDate:   Date
    let endDate:     Date
    let timeRange:   TimeRange

    @State private var selectedDate: Date?

    // MARK: Computed data

    private var days: [Date] {
        let cal = Calendar.current
        var result: [Date] = []
        var cur = cal.startOfDay(for: startDate)
        let last = cal.startOfDay(for: endDate)
        while cur <= last {
            result.append(cur)
            cur = cal.date(byAdding: .day, value: 1, to: cur)!
        }
        return result
    }

    private var intakeByDay: [Date: Double] {
        Dictionary(grouping: foodEntries) { Calendar.current.startOfDay(for: $0.date) }
            .mapValues { $0.reduce(0) { $0 + $1.kcal } }
    }

    // For plans > 60 days, aggregate to weekly buckets to keep bar count manageable
    private var useWeekly: Bool { days.count > 60 }

    private var weeklyBuckets: [[Date]] {
        stride(from: 0, to: days.count, by: 7).map { i in
            Array(days[i..<min(i + 7, days.count)])
        }
    }

    // HealthKit actual burn for a day, or fall back to stable estimate
    private func burnKcal(for day: Date) -> Double {
        burnsByDate[day] ?? tdee
    }

    private var chartBars: [IntakeBar] {
        if useWeekly {
            return weeklyBuckets.flatMap { bucket in
                let start  = bucket[0]
                let intake = bucket.reduce(0.0) { $0 + (intakeByDay[$1] ?? 0) }
                let burn   = bucket.reduce(0.0) { $0 + burnKcal(for: $1) }
                return [
                    IntakeBar(date: start, category: .intake, kcal: intake),
                    IntakeBar(date: start, category: .burn, kcal: burn),
                ]
            }
        }
        return days.flatMap { day in [
            IntakeBar(date: day, category: .intake, kcal: intakeByDay[day] ?? 0),
            IntakeBar(date: day, category: .burn, kcal: burnKcal(for: day)),
        ]}
    }

    private var underBudgetDays: [Date] {
        guard !useWeekly else { return [] }
        return days.filter { day in
            let intake = intakeByDay[day] ?? 0
            return intake > 0 && intake < tdee
        }
    }

    private var selectedDay: Date? {
        guard let d = selectedDate else { return nil }
        return Calendar.current.startOfDay(for: d)
    }

    private var xAxisDates: [Date] {
        switch timeRange {
        case .week: return days
        case .month:
            return stride(from: 0, through: days.count - 1, by: 5).map { days[$0] }
        case .plan:
            if useWeekly {
                let buckets = weeklyBuckets
                let step = max(1, buckets.count / 6)
                return stride(from: 0, through: buckets.count - 1, by: step).map { buckets[$0][0] }
            }
            let n = days.count
            if n <= 14 { return days }
            let step = max(1, n / 6)
            return stride(from: 0, through: n - 1, by: step).map { days[$0] }
        }
    }

    // MARK: Body

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(FitCycleLocalization.string("摄入与消耗"))
                    .fitCycleCardTitle()
                Spacer()
                legendDots
            }

            // Selection info
            if let day = selectedDay {
                selectionInfoRow(day: day)
                    .transition(.opacity)
            }

            Chart {
                // Grouped bars
                ForEach(chartBars) { bar in
                    BarMark(
                        x: .value(FitCycleLocalization.string("日期"), bar.date, unit: .day),
                        y: .value(FitCycleLocalization.string("千卡"), bar.kcal),
                        width: .ratio(0.8)
                    )
                    .foregroundStyle(bar.category == .intake
                                     ? Color("IntakeColor")
                                     : Color("BurnColor").opacity(0.45))
                    .position(by: .value(FitCycleLocalization.string("类型"), bar.category.label))
                }

                // Under-budget dots
                ForEach(underBudgetDays, id: \.self) { day in
                    PointMark(
                        x: .value(FitCycleLocalization.string("日期"), day, unit: .day),
                        y: .value(FitCycleLocalization.string("千卡"), intakeByDay[day] ?? 0)
                    )
                    .foregroundStyle(Color("IntakeColor"))
                    .symbolSize(36)
                }

                // Selection rule
                if let d = selectedDate {
                    RuleMark(x: .value(FitCycleLocalization.string("选中"), d, unit: .day))
                        .foregroundStyle(.secondary.opacity(0.25))
                        .lineStyle(StrokeStyle(lineWidth: 1))
                }
            }
            .chartXSelection(value: $selectedDate)
            .chartXAxis {
                AxisMarks(values: xAxisDates) { _ in
                    AxisValueLabel(format: .dateTime.month().day())
                    AxisGridLine()
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { _ in
                    AxisValueLabel()
                    AxisGridLine()
                }
            }
            .chartScrollableAxes(timeRange == .week ? [] : .horizontal)
            .frame(height: 200)
        }
        .padding(FitCycleLayout.compactCardPadding)
        .fitCycleCard()
    }

    // MARK: Sub-views

    private var legendDots: some View {
        HStack(spacing: 10) {
            legendItem(color: Color("IntakeColor"), label: FitCycleLocalization.string("摄入"))
            legendItem(color: Color("BurnColor").opacity(0.6), label: FitCycleLocalization.string("总消耗"))
        }
    }

    private func legendItem(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 12, height: 8)
            Text(label).font(.caption2).foregroundStyle(.secondary)
        }
    }

    private func selectionInfoRow(day: Date) -> some View {
        let intake = intakeByDay[day] ?? 0
        let burn   = burnKcal(for: day)
        return HStack {
            Text(day, format: .dateTime.month().day()).font(.caption).foregroundStyle(.secondary)
            Spacer()
            Text(String(format: FitCycleLocalization.string("摄入 %lld kcal"), Int(intake)))
                .font(.caption.weight(.medium)).foregroundStyle(Color("IntakeColor"))
            Text(String(format: FitCycleLocalization.string("总消耗 %lld kcal"), Int(burn)))
                .font(.caption.weight(.medium)).foregroundStyle(Color("BurnColor"))
        }
        .padding(.vertical, 2)
    }
}
