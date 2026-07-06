import SwiftUI
import Charts

// MARK: - Helper types

private struct IdealPoint: Identifiable {
    let id   = UUID()
    let date: Date
    let weight: Double
}

private struct BMIPoint: Identifiable {
    let id    = UUID()
    let date: Date
    let value: Double
}

// MARK: - View

struct WeightBMIChartView: View {
    let weightEntries: [WeightEntry]
    let plan:          Plan?
    let heightCm:      Double
    var startDate: Date = .distantPast   // pins chart X axis start
    var endDate:   Date = .distantFuture // pins chart X axis end

    @State private var showBMI = false

    private let engine = CalculationEngine()

    // MARK: Computed

    private var sorted: [WeightEntry] { weightEntries.sorted { $0.date < $1.date } }

    private var idealPath: [IdealPoint] {
        guard let p = plan else { return [] }
        let end = Calendar.current.date(byAdding: .day, value: p.duration.days - 1, to: p.startDate)!
        return [
            IdealPoint(date: p.startDate,  weight: p.startWeightKg),
            IdealPoint(date: end,           weight: p.targetWeightKg),
        ]
    }

    private var bmiPoints: [BMIPoint] {
        sorted.map { BMIPoint(date: $0.date, value: bmi($0.weightKg)) }
    }

    private var idealBMIPath: [IdealPoint] {
        idealPath.map { IdealPoint(date: $0.date, weight: bmi($0.weight)) }
    }

    private func bmi(_ kg: Double) -> Double {
        engine.calculateBMI(weightKg: kg, heightCm: heightCm)
    }

    // Ideal weight today (linear interpolation along plan)
    private var idealWeightToday: Double? {
        guard let p = plan, !idealPath.isEmpty else { return nil }
        let cal = Calendar.current
        let totalDays = Double(max(1, p.duration.days - 1))
        let passed    = Double(max(0, cal.dateComponents([.day], from: p.startDate, to: Date()).day ?? 0))
        let fraction  = min(1.0, passed / totalDays)
        return p.startWeightKg + (p.targetWeightKg - p.startWeightKg) * fraction
    }

    // positive diff = behind (actual heavier); negative = ahead (actual lighter)
    private var vsIdealDiff: Double? {
        guard let ideal = idealWeightToday, let actual = sorted.last?.weightKg else { return nil }
        return actual - ideal
    }

    // Unified X axis domain — pins to startDate/endDate so all 3 trend charts share the same range.
    // Falls back to actual data span when using default .distantPast/.distantFuture.
    private var xDomain: ClosedRange<Date> {
        let allDates = sorted.map { $0.date } + idealPath.map { $0.date }
        let lo = max(startDate, allDates.min() ?? startDate)
        let hi = min(endDate, allDates.max() ?? endDate)
        guard lo < hi else { return startDate...endDate }
        return lo...hi
    }

    // Number of days spanned by xDomain — used to compute label stride.
    private var xDomainDays: Int {
        max(1, Calendar.current.dateComponents([.day], from: xDomain.lowerBound, to: xDomain.upperBound).day ?? 7)
    }

    private var weightYDomain: ClosedRange<Double> {
        let values = sorted.map { $0.weightKg } + idealPath.map { $0.weight }
        guard let lo = values.min(), let hi = values.max() else { return 55...90 }
        // Ensure at least 5 kg visible range so chart doesn't look compressed when data span is narrow.
        let margin = max(1.5, (hi - lo) * 0.15)
        let half   = max((hi - lo) / 2 + margin, 2.5)
        let center = (lo + hi) / 2
        return (center - half)...(center + half)
    }

    private var bmiYDomain: ClosedRange<Double> {
        let values = bmiPoints.map { $0.value } + idealBMIPath.map { $0.weight }
        guard let lo = values.min(), let hi = values.max() else { return 15...30 }
        return (min(lo, 16.0) - 1)...(max(hi, 25.0) + 1)
    }

    // MARK: Body

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(FitCycleLocalization.string(showBMI ? "BMI 曲线" : "体重趋势"))
                    .fitCycleCardTitle()
                Spacer()
                Toggle("BMI", isOn: $showBMI)
                    .toggleStyle(.button)
                    .controlSize(.mini)
                    .font(.caption)
            }

            if sorted.isEmpty && idealPath.isEmpty {
                emptyState
            } else if sorted.count < 2 {
                insufficientDataState
            } else {
                Group {
                    if showBMI { bmiChart } else { weightChart }
                }
                .frame(height: 210)
                .clipped()
                .animation(.easeInOut(duration: 0.2), value: showBMI)

                if let diff = vsIdealDiff {
                    progressSummary(diff: diff)
                }
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .fitCycleCard()
    }

    // MARK: Sub-charts

    private var weightChart: some View {
        Chart {
            // Ideal path (dashed)
            ForEach(idealPath) { pt in
                LineMark(
                    x: .value(FitCycleLocalization.string("日期"), pt.date),
                    y: .value(FitCycleLocalization.string("体重"), pt.weight)
                )
                .foregroundStyle(.secondary.opacity(0.45))
                .lineStyle(StrokeStyle(lineWidth: 2, dash: [5, 4]))
                .accessibilityLabel(FitCycleLocalization.string("理想路径"))
            }

            // Actual weight
            ForEach(sorted) { entry in
                LineMark(
                    x: .value(FitCycleLocalization.string("日期"), entry.date),
                    y: .value(FitCycleLocalization.string("体重"), entry.weightKg)
                )
                .foregroundStyle(Color("WeightColor"))
                .interpolationMethod(.catmullRom)

                AreaMark(
                    x: .value(FitCycleLocalization.string("日期"), entry.date),
                    y: .value(FitCycleLocalization.string("体重"), entry.weightKg)
                )
                .foregroundStyle(LinearGradient(
                    colors: [Color("WeightColor").opacity(0.22), .clear],
                    startPoint: .top, endPoint: .bottom
                ))
                .interpolationMethod(.catmullRom)
            }

            // Target reference line
            if let p = plan {
                RuleMark(y: .value(FitCycleLocalization.string("目标"), p.targetWeightKg))
                    .foregroundStyle(Color("WeightColor").opacity(0.4))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    .annotation(position: .topTrailing, spacing: 4) {
                        Text(String(format: FitCycleLocalization.string("目标 %.1f kg"), p.targetWeightKg))
                            .font(.caption2)
                            .foregroundStyle(Color("WeightColor").opacity(0.7))
                    }
            }
        }
        .chartYScale(domain: weightYDomain)
        .chartXScale(domain: xDomain)
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { _ in
                AxisValueLabel()
                AxisGridLine()
            }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: max(1, xDomainDays / 3))) { _ in
                AxisValueLabel(format: .dateTime.month().day())
                AxisGridLine()
            }
        }
    }

    private var bmiChart: some View {
        Chart {
            // Ideal BMI path (dashed)
            ForEach(idealBMIPath) { pt in
                LineMark(
                    x: .value(FitCycleLocalization.string("日期"), pt.date),
                    y: .value("BMI", pt.weight)
                )
                .foregroundStyle(.secondary.opacity(0.45))
                .lineStyle(StrokeStyle(lineWidth: 2, dash: [5, 4]))
            }

            // Actual BMI
            ForEach(bmiPoints) { pt in
                LineMark(
                    x: .value(FitCycleLocalization.string("日期"), pt.date),
                    y: .value("BMI", pt.value)
                )
                .foregroundStyle(Color("WeightColor"))
                .interpolationMethod(.catmullRom)

                PointMark(
                    x: .value(FitCycleLocalization.string("日期"), pt.date),
                    y: .value("BMI", pt.value)
                )
                .foregroundStyle(Color("WeightColor"))
                .symbolSize(30)
            }

            // Normal BMI range reference lines
            RuleMark(y: .value(FitCycleLocalization.string("偏瘦"), 18.5))
                .foregroundStyle(.secondary.opacity(0.35))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                .annotation(position: .bottomLeading) {
                    Text("18.5").font(.caption2).foregroundStyle(.secondary)
                }

            RuleMark(y: .value(FitCycleLocalization.string("超重"), 24.0))
                .foregroundStyle(.secondary.opacity(0.35))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                .annotation(position: .topLeading) {
                    Text("24.0").font(.caption2).foregroundStyle(.secondary)
                }
        }
        .chartYScale(domain: bmiYDomain)
        .chartXScale(domain: xDomain)
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { _ in
                AxisValueLabel()
                AxisGridLine()
            }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: max(1, xDomainDays / 3))) { _ in
                AxisValueLabel(format: .dateTime.month().day())
                AxisGridLine()
            }
        }
    }

    // MARK: Helpers

    private var emptyState: some View {
        HStack(spacing: 10) {
            Image(systemName: "scalemass.fill").foregroundStyle(Color("WeightColor"))
            Text(FitCycleLocalization.string("记录更多体重数据以查看趋势")).font(.subheadline).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
    }

    private var insufficientDataState: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let single = sorted.first {
                HStack(alignment: .lastTextBaseline, spacing: 4) {
                    Text(String(format: "%.1f", single.weightKg))
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .foregroundStyle(Color("WeightColor"))
                    Text("kg").font(.title3.weight(.medium)).foregroundStyle(Color("WeightColor").opacity(0.8))
                }
            }
            Text(FitCycleLocalization.string("暂无足够数据绘制趋势曲线，请继续记录体重"))
                .font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 4)
    }

    private func progressSummary(diff: Double) -> some View {
        let ahead = diff < 0
        let abs   = String(format: "%.1f", Swift.abs(diff))
        let key = ahead ? "当前比理想进度提前 %@ kg" : "当前比理想进度落后 %@ kg"
        return Text(String(format: FitCycleLocalization.string(key), abs))
            .font(.caption)
            .foregroundStyle(ahead ? Color("IntakeColor") : Color("BurnColor"))
    }
}
