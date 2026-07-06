import SwiftUI
import SwiftData

struct ProfileView: View {
    @Query private var profiles: [UserProfile]
    @Query private var plans: [Plan]
    @Query private var milestones: [Milestone]
    @Query(sort: \WeightEntry.date, order: .reverse) private var weights: [WeightEntry]

    private var profile: UserProfile? { profiles.first }
    private var activePlan: Plan? { plans.first(where: { $0.status == .active }) }
    private var completedPlan: Plan? { plans.first(where: { $0.status == .completed }) }
    private var currentPlan: Plan? { activePlan ?? completedPlan ?? plans.first }
    private var latestWeight: WeightEntry? { weights.first }
    private var achievedCount: Int {
        guard let currentPlan else { return 0 }
        return milestones.filter { $0.planId == currentPlan.id }.count
    }
    private var totalAchievementCount: Int {
        MilestoneType.allCases.count
    }

    var body: some View {
        NavigationStack {
            List {
                profileSection
                planSection
                achievementsSection
                dietMethodsSection
                settingsSection
                aboutSection
            }
            .scrollIndicators(.hidden)
            .navigationTitle("profile.title")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    // MARK: - Sections

    @ViewBuilder
    private var profileSection: some View {
        Section {
            if let p = profile {
                NavigationLink {
                    HealthProfileView(
                        profile: p,
                        latestWeight: latestWeight,
                        activePlan: activePlan
                    )
                } label: {
                    ProfileSummaryCard(
                        profile: p,
                        latestWeight: latestWeight,
                        activePlan: activePlan
                    )
                }
                .listRowInsets(FitCycleLayout.profileListRowInsets)
            } else {
                Text("profile.empty")
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("profile.section.healthProfile")
        }
    }

    @ViewBuilder
    private var planSection: some View {
        Section("profile.section.currentPlan") {
            NavigationLink {
                CurrentPlanView()
            } label: {
                CurrentPlanSummaryRow(
                    plan: activePlan ?? completedPlan,
                    profile: profile,
                    latestWeight: latestWeight
                )
            }
            .listRowInsets(FitCycleLayout.profileListRowInsets)
        }
    }

    @ViewBuilder
    private var achievementsSection: some View {
        Section("profile.section.achievements") {
            NavigationLink {
                AchievementsView()
            } label: {
                AchievementsSummaryCard(
                    achievedCount: achievedCount,
                    totalCount: totalAchievementCount
                )
            }
            .listRowInsets(FitCycleLayout.profileListRowInsets)
        }
    }

    private var dietMethodsSection: some View {
        Section("profile.section.dietReference") {
            NavigationLink {
                DietMethodsView()
            } label: {
                Label("profile.dietReference", systemImage: "book.fill")
                    .foregroundStyle(Color.accentColor)
            }
        }
    }

    private var settingsSection: some View {
        Section("profile.section.settings") {
            NavigationLink {
                ProfileSettingsView(
                    profile: profile,
                    activePlan: activePlan,
                    latestWeight: latestWeight
                )
            } label: {
                Label("profile.settings", systemImage: "gearshape.fill")
                    .foregroundStyle(.primary)
            }
        }
    }

    private var aboutSection: some View {
        Section("profile.section.about") {
            NavigationLink {
                AboutView()
            } label: {
                Label("profile.aboutFitCycle", systemImage: "info.circle.fill")
                    .foregroundStyle(.primary)
            }
        }
    }
}

private struct AchievementsSummaryCard: View {
    let achievedCount: Int
    let totalCount: Int

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color("MilestoneColor").opacity(0.14))
                Image(systemName: "medal.fill")
                    .font(.system(size: FitCycleLayout.summaryIconFontSize, weight: .semibold))
                    .foregroundStyle(Color("MilestoneColor"))
            }
            .frame(width: FitCycleLayout.summaryIconSize, height: FitCycleLayout.summaryIconSize)

            VStack(alignment: .leading, spacing: 6) {
                Text("profile.achievements.title")
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text("profile.achievements.subtitle")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("profile.achievements.unlocked.caption")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(String(format: FitCycleLocalization.string("profile.achievements.unlocked.format"), achievedCount))
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Color("MilestoneColor"))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(String(format: FitCycleLocalization.string("profile.achievements.total.format"), totalCount))
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .fitCycleProfileSummaryFrame()
        .contentShape(Rectangle())
    }
}

private struct CurrentPlanSummaryRow: View {
    let plan: Plan?
    let profile: UserProfile?
    let latestWeight: WeightEntry?

    private let engine = CalculationEngine()

    private var progress: Double? {
        guard let plan, let latestWeight else { return nil }
        return engine.calculateProgress(
            startWeightKg: plan.startWeightKg,
            currentWeightKg: latestWeight.weightKg,
            targetWeightKg: plan.targetWeightKg
        )
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color("IntakeColor").opacity(0.14))
                Image(systemName: plan == nil ? "calendar.badge.plus" : "calendar")
                    .font(.system(size: FitCycleLayout.summaryIconFontSize, weight: .semibold))
                    .foregroundStyle(Color("IntakeColor"))
            }
            .frame(width: FitCycleLayout.summaryIconSize, height: FitCycleLayout.summaryIconSize)

            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if let progress {
                VStack(alignment: .trailing, spacing: 2) {
                    Text("profile.plan.progress")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(String(format: "%.0f%%", progress))
                        .font(.title3.weight(.bold).monospacedDigit())
                        .foregroundStyle(Color("IntakeColor"))
                }
            }
        }
        .fitCycleProfileSummaryFrame()
        .contentShape(Rectangle())
    }

    private var title: LocalizedStringKey {
        guard let plan else { return "profile.plan.empty.title" }
        return plan.status == .active ? "profile.plan.active.title" : "profile.plan.completed.title"
    }

    private var subtitle: String {
        guard let plan else { return FitCycleLocalization.string("profile.plan.empty.subtitle") }
        let unit = profile?.preferredWeightUnit ?? .kilogram
        return String(format: FitCycleLocalization.string("profile.plan.subtitle.format"), plan.duration.profileLabel, unit.formatted(kg: plan.targetWeightKg))
    }
}

extension PlanDuration {
    var profileLabel: String {
        switch self {
        case .d7:  return FitCycleLocalization.string("plan.duration.7d")
        case .d14: return FitCycleLocalization.string("plan.duration.14d")
        case .d21: return FitCycleLocalization.string("plan.duration.21d")
        case .m1:  return FitCycleLocalization.string("plan.duration.1m")
        case .m3:  return FitCycleLocalization.string("plan.duration.3m")
        case .m6:  return FitCycleLocalization.string("plan.duration.6m")
        case .m12: return FitCycleLocalization.string("plan.duration.12m")
        }
    }
}
