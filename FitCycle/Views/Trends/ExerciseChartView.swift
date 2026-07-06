import SwiftUI
import Charts

// MARK: - Data

private struct ExerciseBar: Identifiable {
    let id   = UUID()
    let date: Date
    let type: String
    let kcal: Double
}

// MARK: - View

struct ExerciseChartView: View {
    let exerciseEntries: [ExerciseEntry]
    let startDate:       Date
    let endDate:         Date
    let timeRange:       TimeRange

    private let maxLegendTypes = 5

    // Warm color palette rooted in BurnColor
    private let palette: [Color] = [
        Color("BurnColor"),
        Color(hue: 0.05, saturation: 0.80, brightness: 0.95),
        Color(hue: 0.10, saturation: 0.85, brightness: 0.90),
        Color(hue: 0.00, saturation: 0.65, brightness: 0.88),
        Color(hue: 0.13, saturation: 0.75, brightness: 0.95),
    ]

    // MARK: Computed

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

    private var topTypes: [String] {
        let totals = Dictionary(grouping: exerciseEntries) { $0.displayName }
            .mapValues { $0.reduce(0) { $0 + $1.kcal } }
        return totals.sorted { $0.value > $1.value }.prefix(maxLegendTypes).map { $0.key }
    }

    private var topTypeSet: Set<String> { Set(topTypes) }

    private var hasOther: Bool {
        exerciseEntries.contains { !topTypeSet.contains($0.displayName) }
    }

    private var legendTypes: [String] {
        var list = topTypes
        if hasOther { list.append(FitCycleLocalization.string("其他")) }
        return list
    }

    private var chartBars: [ExerciseBar] {
        let byDay = Dictionary(grouping: exerciseEntries) {
            Calendar.current.startOfDay(for: $0.date)
        }
        var result: [ExerciseBar] = []
        for day in days {
            guard let entries = byDay[day], !entries.isEmpty else { continue }
            var kcalByType: [String: Double] = [:]
            for e in entries {
                let key = topTypeSet.contains(e.displayName) ? e.displayName : FitCycleLocalization.string("其他")
                kcalByType[key, default: 0] += e.kcal
            }
            for (type, kcal) in kcalByType {
                result.append(ExerciseBar(date: day, type: type, kcal: kcal))
            }
        }
        return result
    }

    private func barColor(_ type: String) -> Color {
        if type == FitCycleLocalization.string("其他") { return .secondary.opacity(0.4) }
        guard let idx = topTypes.firstIndex(of: type) else { return palette[0] }
        return palette[min(idx, palette.count - 1)]
    }

    private var xAxisDates: [Date] {
        switch timeRange {
        case .week: return days
        case .month:
            return stride(from: 0, through: days.count - 1, by: 5).map { days[$0] }
        case .plan:
            let n = days.count
            if n <= 14 { return days }
            return stride(from: 0, through: n - 1, by: max(1, n / 6)).map { days[$0] }
        }
    }

    // MARK: Stats

    private var totalMinutes: Int { Int(exerciseEntries.reduce(0) { $0 + $1.durationMinutes }) }
    private var totalKcal:    Double { exerciseEntries.reduce(0) { $0 + $1.kcal } }
    private var activeDays:   Int {
        Set(exerciseEntries.map { Calendar.current.startOfDay(for: $0.date) }).count
    }

    // MARK: Body

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(FitCycleLocalization.string("运动记录"))
                .fitCycleCardTitle()

            Text(String(format: FitCycleLocalization.string("累计 %lld 分钟 · 消耗 %lld kcal · %lld 天有记录"), totalMinutes, Int(totalKcal), activeDays))
                .font(.caption)
                .foregroundStyle(.secondary)

            if exerciseEntries.isEmpty {
                emptyState
            } else {
                Chart(chartBars) { bar in
                    BarMark(
                        x: .value(FitCycleLocalization.string("日期"), bar.date, unit: .day),
                        y: .value(FitCycleLocalization.string("千卡"), bar.kcal),
                        width: .ratio(0.7)
                    )
                    .foregroundStyle(barColor(bar.type))
                }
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
                .frame(height: 160)

                legendGrid
            }
        }
        .padding(FitCycleLayout.compactCardPadding)
        .fitCycleCard()
    }

    private var emptyState: some View {
        HStack(spacing: 10) {
            Image(systemName: "figure.run").foregroundStyle(Color("BurnColor"))
            Text(FitCycleLocalization.string("此时间范围内暂无运动记录"))
                .font(.subheadline).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
    }

    private var legendGrid: some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), alignment: .leading), count: 3),
            spacing: 6
        ) {
            ForEach(legendTypes, id: \.self) { type in
                HStack(spacing: 5) {
                    Circle().fill(barColor(type)).frame(width: 8, height: 8)
                    Text(type).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                }
            }
        }
    }
}
