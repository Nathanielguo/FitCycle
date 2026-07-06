import SwiftUI
import SwiftData
import UIKit

struct AchievementsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(MilestoneService.self) private var milestoneService

    @Query private var milestones: [Milestone]
    @Query(sort: \Plan.createdAt, order: .reverse) private var plans: [Plan]

    @State private var selectedAchievement: SelectedAchievement? = nil
    @State private var achievementHapticTrigger = 0

    private var plan: Plan? {
        plans.first(where: { $0.status == .active }) ?? plans.first
    }

    private var planMilestones: [Milestone] {
        guard let p = plan else { return [] }
        return milestones.filter { $0.planId == p.id }
    }

    private var achievedCount: Int { planMilestones.count }
    private let totalCount = MilestoneType.allCases.count

    var body: some View {
        ScrollView {
            VStack(spacing: FitCycleLayout.cardVerticalSpacing) {
                heroCard
                progressHeader
                ForEach(BadgeSection.all, id: \.id) { section in
                    sectionView(section)
                }
            }
            .padding(.horizontal, FitCycleLayout.pageHorizontalPadding)
            .padding(.vertical, FitCycleLayout.pageVerticalPadding)
        }
        .scrollIndicators(.hidden)
        .background(Color(.systemGroupedBackground))
        .navigationTitle("achievements.navigationTitle")
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.impact(weight: .light), trigger: achievementHapticTrigger)
        .fullScreenCover(item: $selectedAchievement) { selection in
            AchievementDetailView(
                type: selection.type,
                milestone: planMilestones.first { $0.type == selection.type },
                tint: selection.tint
            )
        }
        .task {
            milestoneService.backfillLowerMilestones(context: modelContext)
        }
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("achievements.hero.title")
                        .font(.title2.weight(.bold))
                    Text("achievements.hero.subtitle")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "medal.fill")
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(Color("MilestoneColor"))
            }

            HStack(alignment: .lastTextBaseline, spacing: 6) {
                Text("\(achievedCount)")
                    .font(.system(size: 46, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Color("MilestoneColor"))
                    .contentTransition(.numericText())
                Text("achievements.unlocked.label")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color("MilestoneColor").opacity(0.78))
                    .lineLimit(2)
                    .minimumScaleFactor(0.78)
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                    Text("achievements.unlockRate")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(String(format: "%.0f%%", totalCount > 0 ? Double(achievedCount) / Double(totalCount) * 100 : 0))
                        .font(.title2.weight(.bold).monospacedDigit())
                        .foregroundStyle(Color("MilestoneColor"))
                    Text(String(format: FitCycleLocalization.string("achievements.total.format"), totalCount))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fitCycleCard()
    }

    @ViewBuilder
    private var progressHeader: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: FitCycleLocalization.string("achievements.unlockedHeader.format"), achievedCount))
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text("achievements.unlockedHeader.subtitle")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            ZStack {
                Circle()
                    .stroke(Color(.systemFill), lineWidth: 6)
                    .frame(width: 56, height: 56)
                Circle()
                    .trim(from: 0, to: totalCount > 0 ? CGFloat(achievedCount) / CGFloat(totalCount) : 0)
                    .stroke(Color("MilestoneColor"), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .frame(width: 56, height: 56)
                    .rotationEffect(.degrees(-90))
                Image(systemName: "medal.fill")
                    .font(.title3)
                    .foregroundStyle(Color("MilestoneColor"))
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .fitCycleCard()
    }

    @ViewBuilder
    private func sectionView(_ section: BadgeSection) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(section.title, systemImage: section.icon)
                .font(.headline)
                .foregroundStyle(section.tint)

            LazyVGrid(
                columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())],
                spacing: FitCycleLayout.sectionTitleSpacing
            ) {
                ForEach(section.types, id: \.self) { type in
                    let achieved = planMilestones.first(where: { $0.type == type })
                    BadgeCell(type: type, achieved: achieved, tint: section.tint)
                        .onTapGesture {
                            achievementHapticTrigger += 1
                            selectedAchievement = SelectedAchievement(type: type, tint: section.tint)
                        }
                }
            }
        }
        .padding(FitCycleLayout.cardPadding)
        .fitCycleCard()
    }
}

// MARK: - Section definitions

struct BadgeSection {
    let id: String
    let title: LocalizedStringKey
    let icon: String
    let tint: Color
    let types: [MilestoneType]

    static let all: [BadgeSection] = [
        .init(id: "start", title: "achievements.section.start", icon: "flag.fill", tint: Color("MilestoneColor"), types: [
            .firstLog, .firstExercise, .firstWeight, .activeDay, .allMeals
        ]),
        .init(id: "progress", title: "achievements.section.progress", icon: "arrow.down.circle.fill", tint: Color("IntakeColor"), types: [
            .progress1, .progress3, .progress5, .progress10, .progress25, .progress50, .progress75, .progress90, .progress100
        ]),
        .init(id: "streak", title: "achievements.section.streak", icon: "flame.fill", tint: Color("BurnColor"), types: [
            .streak3, .streak7, .streak14, .streak21, .streak30, .streak50, .streak60,
            .streak90, .streak100, .dataFullWeek, .dataFullMonth
        ]),
        .init(id: "diet", title: "achievements.section.diet", icon: "fork.knife.circle.fill", tint: Color("MilestoneColor"), types: [
            .earlyBreakfast3, .earlyBreakfast7, .perfectDay
        ]),
        .init(id: "logging", title: "achievements.section.logging", icon: "doc.text.fill", tint: Color("IntakeColor"), types: [
            .logs10, .logs50, .logs100, .logs200, .logs365, .logs500, .logs1000
        ]),
        .init(id: "exercise", title: "achievements.section.exercise", icon: "figure.run", tint: Color("BurnColor"), types: [
            .exercise5, .exercise20, .exercise50, .exercise100, .exercise200,
            .exerciseVariety3, .exerciseVariety5, .weeklyActive
        ]),
        .init(id: "weight", title: "achievements.section.weight", icon: "scalemass.fill", tint: Color("WeightColor"), types: [
            .weightLoss1, .weightLoss2, .weightLoss3, .weightLoss5, .weightLoss7, .weightLoss10,
            .weightLoss15, .weightLoss20, .weightLoss30, .weightLoss40, .weightLoss50
        ]),
        .init(id: "cycle", title: "achievements.section.cycle", icon: "graduationcap.fill", tint: Color("MilestoneColor"), types: [
            .cycleComplete, .secondCycle, .thirdCycle
        ]),
    ]
}

private struct SelectedAchievement: Identifiable {
    let type: MilestoneType
    let tint: Color

    var id: String { type.rawValue }
}

// MARK: - Badge cell

private struct BadgeCell: View {
    let type: MilestoneType
    let achieved: Milestone?
    let tint: Color

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(achieved != nil
                          ? tint.opacity(0.15)
                          : Color(.systemFill))
                    .frame(width: 60, height: 60)

                Image(systemName: type.symbolName)
                    .font(.system(size: 26))
                    .foregroundStyle(achieved != nil
                                     ? tint
                                     : Color(.systemGray3))
            }

            Text(type.displayName)
                .font(.caption.weight(.medium))
                .foregroundStyle(achieved != nil ? .primary : .secondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)

            if let m = achieved {
                Text(FitCycleLocalization.formattedMonthDay(m.achievedAt))
                    .font(.caption2)
                    .foregroundStyle(tint)
            } else {
                Text("achievements.locked")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(achieved != nil ? tint.opacity(0.08) : Color(.systemFill).opacity(0.6))
        .clipShape(RoundedRectangle(cornerRadius: FitCycleLayout.insetPanelRadius, style: .continuous))
        .opacity(achieved != nil ? 1.0 : 0.55)
    }
}

// MARK: - Full screen achievement detail

private struct AchievementDetailView: View {
    let type: MilestoneType
    let milestone: Milestone?
    let tint: Color

    @Environment(\.dismiss) private var dismiss
    @State private var appeared = false
    @State private var iconPulse = 0

    private var achieved: Bool { milestone != nil }
    private var detailTint: Color { achieved ? tint : Color(.systemGray2) }

    var body: some View {
        ZStack {
            type.detailGradient(tint: detailTint)
                .ignoresSafeArea()

            AchievementAuraView(color: detailTint, active: appeared)
                .ignoresSafeArea()
                .allowsHitTesting(false)

            if achieved {
                AchievementSparkLayer(color: detailTint, active: appeared)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)

                AchievementRibbonLayer(color: detailTint, active: appeared)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }

            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.headline.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(.white.opacity(0.18))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, FitCycleLayout.cardPadding)
                .padding(.top, 18)

                Spacer(minLength: 20)

                VStack(spacing: 24) {
                    AchievementMedalStage(
                        systemImage: type.symbolName,
                        tint: detailTint,
                        achieved: achieved,
                        appeared: appeared,
                        pulse: iconPulse
                    )

                    VStack(spacing: 8) {
                        Text(type.displayName)
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)

                        Text(FitCycleLocalization.string(achieved ? "achievements.status.unlocked" : "achievements.status.locked"))
                            .font(.headline)
                            .foregroundStyle(.white.opacity(0.82))
                    }
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 12)
                    .animation(.easeOut(duration: 0.36).delay(0.12), value: appeared)
                }

                Spacer(minLength: 24)

                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        Label(FitCycleLocalization.string(achieved ? "achievements.detail.record" : "achievements.detail.requirement"), systemImage: achieved ? "checkmark.seal.fill" : "lock.fill")
                            .font(.headline)
                            .foregroundStyle(.white)
                        Spacer()
                    }

                    Text(achieved ? type.detailUnlockedText : type.unlockRequirement)
                        .font(.body)
                        .foregroundStyle(.white.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)

                    Divider()
                        .overlay(.white.opacity(0.25))

                    HStack {
                        detailMetric("achievements.detail.category", value: type.detailCategory)
                        Spacer()
                        detailMetric("achievements.detail.status", value: achieved ? FitCycleLocalization.string("achievements.detail.status.lit") : FitCycleLocalization.string("achievements.detail.status.pending"))
                    }

                    if let milestone {
                        Text(String(format: FitCycleLocalization.string("achievements.detail.achievedAt.format"), formattedAchievementDate(milestone.achievedAt)))
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.7))
                    }
                }
                .padding(22)
                .background(.ultraThinMaterial.opacity(0.72))
                .clipShape(RoundedRectangle(cornerRadius: FitCycleLayout.emphasizedCardRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: FitCycleLayout.emphasizedCardRadius, style: .continuous)
                        .stroke(.white.opacity(0.22), lineWidth: 1)
                )
                .padding(.horizontal, FitCycleLayout.cardPadding)
                .padding(.bottom, 28)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 30)
                .animation(.spring(response: 0.55, dampingFraction: 0.82).delay(0.22), value: appeared)
            }
        }
        .onAppear {
            appeared = true
            if achieved {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                runUnlockedHapticSequence()
            } else {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                runLockedHapticSequence()
            }
        }
    }

    private func runUnlockedHapticSequence() {
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(160))
            UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.82)
            iconPulse += 1
            try? await Task.sleep(for: .milliseconds(240))
            UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: 0.55)
            iconPulse += 1
        }
    }

    private func runLockedHapticSequence() {
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(140))
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 0.42)
            iconPulse += 1
        }
    }

    private func detailMetric(_ title: LocalizedStringKey, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.62))
            Text(value)
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
        }
    }

    private func formattedAchievementDate(_ date: Date) -> String {
        FitCycleLocalization.formattedMonthDay(date, includeYear: true)
    }
}

private struct AchievementAuraView: View {
    let color: Color
    let active: Bool

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let center = CGPoint(x: size.width / 2, y: size.height * 0.36)

                for index in 0..<4 {
                    let phase = sin(t * 0.7 + Double(index)) * 0.5 + 0.5
                    let radius = CGFloat(130 + index * 54) + CGFloat(phase * 24)
                    let rect = CGRect(
                        x: center.x - radius,
                        y: center.y - radius,
                        width: radius * 2,
                        height: radius * 2
                    )
                    context.stroke(
                        Path(ellipseIn: rect),
                        with: .color(color.opacity(active ? 0.18 - Double(index) * 0.028 : 0)),
                        lineWidth: CGFloat(1.2 + phase * 1.8)
                    )
                }
            }
        }
    }
}

private struct AchievementMedalStage: View {
    let systemImage: String
    let tint: Color
    let achieved: Bool
    let appeared: Bool
    let pulse: Int

    @State private var localPulse = false

    var body: some View {
        ZStack {
            radialBeam
            pulseRings
            medalBase
            highlightArc
            medalSymbol
        }
        .frame(width: 260, height: 260)
        .scaleEffect(appeared ? 1 : 0.72)
        .animation(.spring(response: 0.55, dampingFraction: 0.7), value: appeared)
        .onChange(of: pulse) { _, newValue in
            guard newValue > 0 else { return }
            localPulse = true
            Task {
                try? await Task.sleep(for: .milliseconds(220))
                await MainActor.run {
                    localPulse = false
                }
            }
        }
    }

    @ViewBuilder
    private var radialBeam: some View {
        if achieved {
            AchievementRadialBeam(color: tint, active: appeared)
                .frame(width: 260, height: 260)
                .allowsHitTesting(false)
        }
    }

    private var pulseRings: some View {
        ForEach(0..<3, id: \.self) { index in
            let opacity = 0.26 - Double(index) * 0.05
            let side = CGFloat(156 + index * 28)
            let scale = appeared ? CGFloat(1.02 + Double(index) * 0.04) : 0.72
            let visibleOpacity = appeared ? (achieved ? 0.9 : 0.38) : 0
            Circle()
                .stroke(.white.opacity(opacity), lineWidth: CGFloat(1.2 + Double(index)))
                .frame(width: side, height: side)
                .scaleEffect(scale)
                .opacity(visibleOpacity)
                .animation(.easeInOut(duration: 1.25 + Double(index) * 0.18).repeatForever(autoreverses: true), value: appeared)
        }
    }

    private var medalBase: some View {
        Circle()
            .fill(.white.opacity(achieved ? 0.20 : 0.13))
            .frame(width: 156, height: 156)
            .overlay {
                Circle()
                    .stroke(.white.opacity(achieved ? 0.38 : 0.20), lineWidth: 1)
            }
            .shadow(color: tint.opacity(achieved ? 0.38 : 0.12), radius: achieved ? 28 : 12, x: 0, y: 10)
    }

    @ViewBuilder
    private var highlightArc: some View {
        if achieved {
            Circle()
                .trim(from: 0, to: 0.72)
                .stroke(.white.opacity(0.72), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .frame(width: 130, height: 130)
                .rotationEffect(.degrees(appeared ? 330 : -40))
                .opacity(appeared ? 1 : 0)
                .animation(.smooth(duration: 0.82).delay(0.06), value: appeared)
        }
    }

    private var medalSymbol: some View {
        Image(systemName: systemImage)
            .font(.system(size: 74, weight: .semibold))
            .foregroundStyle(.white)
            .symbolEffect(.bounce, value: pulse)
            .symbolEffect(.pulse, value: appeared)
            .opacity(achieved ? 1 : 0.58)
            .scaleEffect(localPulse ? 1.08 : 1)
            .animation(.spring(response: 0.30, dampingFraction: 0.58), value: localPulse)
    }
}

private struct AchievementRadialBeam: View {
    let color: Color
    let active: Bool

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                draw(context: context, size: size, time: timeline.date.timeIntervalSinceReferenceDate)
            }
        }
    }

    private func draw(context: GraphicsContext, size: CGSize, time: TimeInterval) {
        guard active else { return }
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        for index in 0..<18 {
            let angle = Double(index) / 18.0 * .pi * 2 + time * 0.18
            let left = CGPoint(x: center.x + cos(angle - 0.035) * size.width * 0.46,
                               y: center.y + sin(angle - 0.035) * size.height * 0.46)
            let right = CGPoint(x: center.x + cos(angle + 0.035) * size.width * 0.46,
                                y: center.y + sin(angle + 0.035) * size.height * 0.46)
            var path = Path()
            path.move(to: center)
            path.addLine(to: left)
            path.addLine(to: right)
            path.closeSubpath()
            let pulse = sin(time * 1.4 + Double(index)) * 0.5 + 0.5
            let opacity = 0.045 + 0.025 * pulse
            context.fill(path, with: .color((index.isMultiple(of: 3) ? Color.white : color).opacity(opacity)))
        }
    }
}

private struct AchievementSparkLayer: View {
    let color: Color
    let active: Bool

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                guard active else { return }
                let t = timeline.date.timeIntervalSinceReferenceDate
                let center = CGPoint(x: size.width / 2, y: size.height * 0.36)

                for index in 0..<34 {
                    let base = Double(index) / 34.0 * .pi * 2
                    let spin = t * (0.18 + Double(index % 5) * 0.015)
                    let radius = CGFloat(104 + (index % 7) * 18)
                    let pulse = CGFloat(sin(t * 1.8 + Double(index)) * 8)
                    let x = center.x + cos(base + spin) * (radius + pulse)
                    let y = center.y + sin(base + spin) * (radius + pulse)
                    let side = CGFloat(2 + index % 4)
                    let rect = CGRect(x: x, y: y, width: side, height: side)
                    context.fill(
                        Path(ellipseIn: rect),
                        with: .color((index.isMultiple(of: 3) ? .white : color).opacity(0.58))
                    )
                }
            }
        }
    }
}

private struct AchievementRibbonLayer: View {
    let color: Color
    let active: Bool

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                draw(context: context, size: size, time: timeline.date.timeIntervalSinceReferenceDate)
            }
        }
    }

    private func draw(context: GraphicsContext, size: CGSize, time: TimeInterval) {
        guard active else { return }
        for index in 0..<7 {
            let progress = (time * (0.045 + Double(index) * 0.006) + Double(index) * 0.17)
                .truncatingRemainder(dividingBy: 1.35)
            let y = size.height * CGFloat(progress - 0.16)
            let startX = size.width * CGFloat(0.06 + Double(index % 3) * 0.18)
            let end = CGPoint(x: size.width - startX * 0.5, y: y + CGFloat(80 + index * 8))
            var path = Path()
            path.move(to: CGPoint(x: startX, y: y))
            path.addCurve(
                to: end,
                control1: CGPoint(x: size.width * 0.34, y: y - 46),
                control2: CGPoint(x: size.width * 0.62, y: y + 132)
            )
            context.stroke(
                path,
                with: .color((index.isMultiple(of: 2) ? color : Color.white).opacity(0.10)),
                style: StrokeStyle(lineWidth: CGFloat(1.3 + Double(index % 3)), lineCap: .round)
            )
        }
    }
}

private extension MilestoneType {
    func detailGradient(tint: Color) -> LinearGradient {
        LinearGradient(
            colors: [
                tint.opacity(0.98),
                tint.opacity(0.72),
                Color(.black).opacity(0.92)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var detailCategory: String {
        switch self {
        case .firstLog, .firstExercise, .firstWeight, .activeDay, .allMeals:
            return FitCycleLocalization.string("achievements.category.start")
        case .progress1, .progress3, .progress5, .progress10, .progress25, .progress50, .progress75, .progress90, .progress100:
            return FitCycleLocalization.string("achievements.category.progress")
        case .streak3, .streak7, .streak14, .streak21, .streak30, .streak50, .streak60, .streak90, .streak100:
            return FitCycleLocalization.string("achievements.category.streak")
        case .logs10, .logs50, .logs100, .logs200, .logs365, .logs500, .logs1000:
            return FitCycleLocalization.string("achievements.category.logging")
        case .exercise5, .exercise20, .exercise50, .exercise100, .exercise200, .exerciseVariety3, .exerciseVariety5, .weeklyActive:
            return FitCycleLocalization.string("achievements.category.exercise")
        case .weightLoss1, .weightLoss2, .weightLoss3, .weightLoss5, .weightLoss7, .weightLoss10,
             .weightLoss15, .weightLoss20, .weightLoss30, .weightLoss40, .weightLoss50:
            return FitCycleLocalization.string("achievements.category.weight")
        case .earlyBreakfast3, .earlyBreakfast7, .perfectDay:
            return FitCycleLocalization.string("achievements.category.diet")
        case .dataFullWeek, .dataFullMonth:
            return FitCycleLocalization.string("achievements.category.completeness")
        case .cycleComplete, .secondCycle, .thirdCycle:
            return FitCycleLocalization.string("achievements.category.cycle")
        }
    }

    var detailUnlockedText: String {
        switch self {
        case .firstLog: return FitCycleLocalization.string("第一条饮食记录已经完成。数据从这一刻开始变得可靠。")
        case .firstExercise: return FitCycleLocalization.string("第一条运动记录已经完成。消耗和摄入开始形成闭环。")
        case .firstWeight: return FitCycleLocalization.string("第一次称重已经记录。趋势比单次数字更重要。")
        case .activeDay: return FitCycleLocalization.string("同一天完成饮食与运动记录，计划开始真正运转。")
        case .allMeals: return FitCycleLocalization.string("一天四餐全部记录，饮食结构已经足够清晰。")
        default: return FitCycleLocalization.string("这个节点已经点亮。继续记录，下一枚成就会自然出现。")
        }
    }

    var unlockRequirement: String {
        switch self {
        case .firstLog: return FitCycleLocalization.string("记录任意一餐饮食。")
        case .firstExercise: return FitCycleLocalization.string("记录任意一次运动。")
        case .firstWeight: return FitCycleLocalization.string("记录一次体重。")
        case .activeDay: return FitCycleLocalization.string("同一天内同时记录饮食和运动。")
        case .allMeals: return FitCycleLocalization.string("同一天记录早餐、午餐、晚餐和加餐。")
        case .progress1: return FitCycleLocalization.string("完成当前周期目标进度的 1%。")
        case .progress3: return FitCycleLocalization.string("完成当前周期目标进度的 3%。")
        case .progress5: return FitCycleLocalization.string("完成当前周期目标进度的 5%。")
        case .progress10: return FitCycleLocalization.string("完成当前周期目标进度的 10%。")
        case .progress25: return FitCycleLocalization.string("完成当前周期目标进度的 25%。")
        case .progress50: return FitCycleLocalization.string("完成当前周期目标进度的 50%。")
        case .progress75: return FitCycleLocalization.string("完成当前周期目标进度的 75%。")
        case .progress90: return FitCycleLocalization.string("完成当前周期目标进度的 90%。")
        case .progress100: return FitCycleLocalization.string("完成当前周期目标。")
        case .streak3: return FitCycleLocalization.string("连续 3 天记录饮食或运动。")
        case .streak7: return FitCycleLocalization.string("连续 7 天记录饮食或运动。")
        case .streak14: return FitCycleLocalization.string("连续 14 天记录饮食或运动。")
        case .streak21: return FitCycleLocalization.string("连续 21 天记录饮食或运动。")
        case .streak30: return FitCycleLocalization.string("连续 30 天记录饮食或运动。")
        case .streak50: return FitCycleLocalization.string("连续 50 天记录饮食或运动。")
        case .streak60: return FitCycleLocalization.string("连续 60 天记录饮食或运动。")
        case .streak90: return FitCycleLocalization.string("连续 90 天记录饮食或运动。")
        case .streak100: return FitCycleLocalization.string("连续 100 天记录饮食或运动。")
        case .logs10: return FitCycleLocalization.string("累计记录 10 餐。")
        case .logs50: return FitCycleLocalization.string("累计记录 50 餐。")
        case .logs100: return FitCycleLocalization.string("累计记录 100 餐。")
        case .logs200: return FitCycleLocalization.string("累计记录 200 餐。")
        case .logs365: return FitCycleLocalization.string("累计记录 365 餐。")
        case .logs500: return FitCycleLocalization.string("累计记录 500 餐。")
        case .logs1000: return FitCycleLocalization.string("累计记录 1000 餐。")
        case .exercise5: return FitCycleLocalization.string("累计记录 5 次运动。")
        case .exercise20: return FitCycleLocalization.string("累计记录 20 次运动。")
        case .exercise50: return FitCycleLocalization.string("累计记录 50 次运动。")
        case .exercise100: return FitCycleLocalization.string("累计记录 100 次运动。")
        case .exercise200: return FitCycleLocalization.string("累计记录 200 次运动。")
        case .weightLoss1: return FitCycleLocalization.string("相对历史最高体重减掉 1 kg。")
        case .weightLoss2: return FitCycleLocalization.string("相对历史最高体重减掉 2 kg。")
        case .weightLoss3: return FitCycleLocalization.string("相对历史最高体重减掉 3 kg。")
        case .weightLoss5: return FitCycleLocalization.string("相对历史最高体重减掉 5 kg。")
        case .weightLoss7: return FitCycleLocalization.string("相对历史最高体重减掉 7 kg。")
        case .weightLoss10: return FitCycleLocalization.string("相对历史最高体重减掉 10 kg。")
        case .weightLoss15: return FitCycleLocalization.string("相对历史最高体重减掉 15 kg。")
        case .weightLoss20: return FitCycleLocalization.string("相对历史最高体重减掉 20 kg。")
        case .weightLoss30: return FitCycleLocalization.string("相对历史最高体重减掉 30 kg。")
        case .weightLoss40: return FitCycleLocalization.string("相对历史最高体重减掉 40 kg。")
        case .weightLoss50: return FitCycleLocalization.string("相对历史最高体重减掉 50 kg。")
        case .earlyBreakfast3: return FitCycleLocalization.string("在 3 个不同日期，于早上 9 点前记录早餐。")
        case .earlyBreakfast7: return FitCycleLocalization.string("在 7 个不同日期，于早上 9 点前记录早餐。")
        case .perfectDay: return FitCycleLocalization.string("同一天记录早餐、午餐、晚餐、运动和体重。")
        case .exerciseVariety3: return FitCycleLocalization.string("尝试并记录 3 种不同运动。")
        case .exerciseVariety5: return FitCycleLocalization.string("尝试并记录 5 种不同运动。")
        case .weeklyActive: return FitCycleLocalization.string("任意自然周内至少 3 天有运动记录。")
        case .dataFullWeek: return FitCycleLocalization.string("任意自然周 7 天都有饮食或运动记录。")
        case .dataFullMonth: return FitCycleLocalization.string("连续 30 天都有饮食或运动记录。")
        case .cycleComplete: return FitCycleLocalization.string("完成任意一个减脂周期。")
        case .secondCycle: return FitCycleLocalization.string("创建第二个减脂周期。")
        case .thirdCycle: return FitCycleLocalization.string("创建第三个减脂周期。")
        }
    }
}
