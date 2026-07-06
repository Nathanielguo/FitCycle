import SwiftUI
import WidgetKit

struct FitCycleTodayEntry: TimelineEntry {
    let date: Date
    let snapshot: FitCycleWidgetSnapshot
}

struct FitCycleTodayProvider: TimelineProvider {
    func placeholder(in context: Context) -> FitCycleTodayEntry {
        FitCycleTodayEntry(date: Date(), snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (FitCycleTodayEntry) -> Void) {
        completion(FitCycleTodayEntry(date: Date(), snapshot: FitCycleWidgetSnapshotStore.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FitCycleTodayEntry>) -> Void) {
        let entry = FitCycleTodayEntry(date: Date(), snapshot: FitCycleWidgetSnapshotStore.load())
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

struct FitCycleTodayWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family

    let entry: FitCycleTodayEntry

    var body: some View {
        switch family {
        case .systemMedium:
            FitCycleMediumWidgetView(snapshot: entry.snapshot)
        default:
            FitCycleSmallWidgetView(snapshot: entry.snapshot)
        }
    }
}

struct FitCycleSmallWidgetView: View {
    let snapshot: FitCycleWidgetSnapshot

    private var deficit: Double { snapshot.todayBurnKcal - snapshot.todayIntakeKcal }
    private var isInDeficit: Bool { deficit >= 0 }
    private var accent: Color { isInDeficit ? Color("MilestoneColor") : Color("BurnColor") }
    private var waterRatio: Double {
        guard snapshot.recommendedWaterMl > 0 else { return 0 }
        return snapshot.todayWaterMl / snapshot.recommendedWaterMl
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack {
                FitCycleWidgetBrandHeader(font: .caption.weight(.semibold), logoSize: 22)
                Spacer()
            }

            Spacer(minLength: 0)

            VStack(alignment: .leading, spacing: 0) {
                Text("\(Int(abs(deficit).rounded()))")
                    .font(.system(size: 42, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.62)
                    .foregroundStyle(accent)
                Text(isInDeficit ? "widget.deficit.remaining" : "widget.deficit.over")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 7) {
                FitCycleWidgetSummaryLine(
                    systemImage: "scalemass.fill",
                    value: weightValue,
                    detail: weightDetail,
                    tint: Color("WeightColor")
                )
                FitCycleWidgetSummaryLine(
                    systemImage: "drop.fill",
                    value: String(format: "%.1f L", snapshot.todayWaterMl / 1000),
                    detail: "\(Int(min(max(waterRatio, 0), 1.5) * 100))%",
                    tint: Color("BMIColor")
                )
            }
        }
        .padding(14)
        .widgetURL(URL(string: "fitcycle://today"))
        .containerBackground(.fill.tertiary, for: .widget)
    }

    private var weightValue: String {
        guard let value = snapshot.weightValue else {
            return String(localized: "widget.weight.empty")
        }
        return String(format: "%.1f %@", value, snapshot.weightUnit)
    }

    private var weightDetail: String {
        guard let trend = snapshot.weightTrendValue else {
            if let progress = snapshot.weightProgressPercent {
                return String(format: String(localized: "widget.weight.progress.format"), Int(progress.rounded()))
            }
            return String(localized: "widget.weight.emptyDetail")
        }
        if abs(trend) < 0.05 {
            return String(localized: "widget.weight.stable")
        }
        return String(format: trend < 0 ? String(localized: "widget.weight.down.format") : String(localized: "widget.weight.up.format"), abs(trend))
    }
}

struct FitCycleMediumWidgetView: View {
    let snapshot: FitCycleWidgetSnapshot

    private var deficit: Double { snapshot.todayBurnKcal - snapshot.todayIntakeKcal }
    private var isInDeficit: Bool { deficit >= 0 }
    private var accent: Color { isInDeficit ? Color("MilestoneColor") : Color("BurnColor") }
    private var waterRatio: Double {
        guard snapshot.recommendedWaterMl > 0 else { return 0 }
        return snapshot.todayWaterMl / snapshot.recommendedWaterMl
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                FitCycleWidgetBrandHeader(font: .headline.weight(.semibold), logoSize: 22)
                Spacer(minLength: 8)
                Text(isInDeficit ? "widget.deficit.remaining" : "widget.deficit.over")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(accent)
                    .lineLimit(1)
            }

            HStack(alignment: .lastTextBaseline, spacing: 5) {
                Image(systemName: "flame.fill")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(accent)
                Text("\(Int(abs(deficit).rounded()))")
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.58)
                    .foregroundStyle(accent)
                Text("widget.unit.kcal")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(accent.opacity(0.78))
                Spacer(minLength: 6)
            }
            .lineLimit(1)

            HStack(spacing: 6) {
                FitCycleWidgetCompactMetric(
                    titleKey: "widget.water.title",
                    value: String(format: "%.1f L", snapshot.todayWaterMl / 1000),
                    detail: "\(Int(min(max(waterRatio, 0), 1.5) * 100))%",
                    systemImage: "drop.fill",
                    tint: Color("BMIColor")
                )

                FitCycleWidgetCompactMetric(
                    titleKey: "widget.plan.title",
                    value: planValue,
                    detail: planDetail,
                    systemImage: "calendar",
                    tint: Color("IntakeColor")
                )

                FitCycleWidgetCompactMetric(
                    titleKey: "widget.weight.title",
                    value: weightValue,
                    detail: weightDetail,
                    systemImage: "scalemass.fill",
                    tint: Color("WeightColor")
                )
            }
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .padding(12)
        .widgetURL(URL(string: "fitcycle://today"))
        .containerBackground(.fill.tertiary, for: .widget)
    }

    private var planValue: String {
        guard snapshot.hasPlan, let days = snapshot.daysRemaining else {
            return String(localized: "widget.plan.empty")
        }
        return String(format: String(localized: "widget.plan.daysRemaining.format"), days)
    }

    private var planDetail: String {
        guard snapshot.hasPlan, let current = snapshot.currentPlanDay, let total = snapshot.totalPlanDays else {
            return String(localized: "widget.plan.emptyDetail")
        }
        return String(format: String(localized: "widget.plan.day.format"), current, total)
    }

    private var weightValue: String {
        guard let value = snapshot.weightValue else {
            return String(localized: "widget.weight.empty")
        }
        return String(format: "%.1f %@", value, snapshot.weightUnit)
    }

    private var weightDetail: String {
        guard let trend = snapshot.weightTrendValue else {
            if let progress = snapshot.weightProgressPercent {
                return String(format: String(localized: "widget.weight.progress.format"), Int(progress.rounded()))
            }
            return String(localized: "widget.weight.emptyDetail")
        }
        if abs(trend) < 0.05 {
            return String(localized: "widget.weight.stable")
        }
        return String(format: trend < 0 ? String(localized: "widget.weight.down.format") : String(localized: "widget.weight.up.format"), abs(trend))
    }
}

struct FitCycleWidgetCompactMetric: View {
    let titleKey: LocalizedStringKey
    let value: String
    let detail: String
    let systemImage: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 5) {
                Image(systemName: systemImage)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(tint)
                Text(titleKey)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }

            Text(value)
                .font(.caption.weight(.bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            Text(detail)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.58)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 5)
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .background(Color(.secondarySystemFill).opacity(0.42), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

struct FitCycleWidgetHeroMetric: View {
    let titleKey: LocalizedStringKey
    let value: String
    let unitKey: LocalizedStringKey
    let systemImage: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(titleKey, systemImage: systemImage)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)

            HStack(alignment: .lastTextBaseline, spacing: 4) {
                Text(value)
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.58)
                    .foregroundStyle(tint)
                Text(unitKey)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(tint.opacity(0.78))
            }

            Text("widget.deficit.prompt")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(12)
        .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

struct FitCycleWidgetMiniMetric: View {
    let titleKey: LocalizedStringKey
    let value: String
    let detail: String
    let systemImage: String
    let tint: Color
    let progress: Double
    var showsProgress = true

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(tint)
                Text(titleKey)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer(minLength: 4)
                Text(detail)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }

            HStack(alignment: .center, spacing: 8) {
                Text(value)
                    .font(.caption.weight(.bold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                if showsProgress {
                    FitCycleWidgetProgressBar(value: progress, tint: tint)
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color(.secondarySystemFill).opacity(0.55), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

struct FitCycleWidgetBrandHeader: View {
    let font: Font
    let logoSize: CGFloat

    var body: some View {
        HStack(spacing: 7) {
            FitCycleWidgetLogo(size: logoSize)
            Text("widget.title.today")
                .font(font)
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }
}

struct FitCycleWidgetLogo: View {
    let size: CGFloat

    var body: some View {
        Image(systemName: "flame.circle.fill")
            .font(.system(size: size, weight: .bold))
            .symbolRenderingMode(.hierarchical)
            .foregroundStyle(.primary)
            .frame(width: size, height: size)
    }
}

struct FitCycleWidgetSummaryLine: View {
    let systemImage: String
    let value: String
    let detail: String
    let tint: Color

    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: systemImage)
                .font(.caption.weight(.bold))
                .foregroundStyle(tint)
                .frame(width: 16)
            Text(value)
                .font(.caption.weight(.bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.78)
            Spacer(minLength: 4)
            Text(detail)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }
}

struct FitCycleWidgetProgressBar: View {
    let value: Double
    let tint: Color

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Color(.systemFill))
                Capsule()
                    .fill(tint)
                    .frame(width: proxy.size.width * min(max(value, 0), 1))
            }
        }
        .frame(height: 5)
    }
}

struct FitCycleTodayWidget: Widget {
    let kind = "FitCycleTodayWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: FitCycleTodayProvider()) { entry in
            FitCycleTodayWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("widget.displayName")
        .description("widget.description")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

@main
struct FitCycleWidgetBundle: WidgetBundle {
    var body: some Widget {
        FitCycleTodayWidget()
    }
}
