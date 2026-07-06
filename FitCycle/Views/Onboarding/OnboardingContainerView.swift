import SwiftUI
import SwiftData

struct OnboardingContainerView: View {
    private enum Mode {
        case firstRun
        case editExisting(profile: UserProfile?, plan: Plan?, latestWeight: WeightEntry?)
    }

    @State private var state: OnboardingState
    @State private var currentStep: Int = 0
    @State private var forward: Bool = true
    @State private var progressPulse = false

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @AppStorage("app_language") private var appLanguage = ""
    @AppStorage("app_appearance") private var appAppearance = ""

    private let mode: Mode
    private let totalSteps = 7

    init() {
        mode = .firstRun
        _state = State(initialValue: OnboardingState())
    }

    init(profile: UserProfile?, plan: Plan?, latestWeight: WeightEntry?) {
        mode = .editExisting(profile: profile, plan: plan, latestWeight: latestWeight)
        _state = State(initialValue: OnboardingState(profile: profile, plan: plan, latestWeight: latestWeight))
    }

    var body: some View {
        VStack(spacing: 0) {
            if currentStep > 0 {
                progressHeader
                    .padding(.top, 4)
                    .padding(.horizontal)
            }

            stepContent
                .id(currentStep)
                .transition(stepTransition)
                .animation(.spring(response: 0.42, dampingFraction: 0.86), value: currentStep)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color(.systemGroupedBackground))
        .toolbar(.hidden, for: .tabBar)
    }

    // MARK: - Progress Header

    private var progressHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(String(format: FitCycleLocalization.string("onboarding.progress.format"), currentStep, totalSteps))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())
                Spacer()
                Text(stepTitle)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.accentColor)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(.systemFill))
                        .frame(height: 6)
                    Capsule()
                        .fill(Color.accentColor)
                        .frame(width: geo.size.width * CGFloat(currentStep) / CGFloat(totalSteps), height: 6)
                        .shadow(color: Color.accentColor.opacity(progressPulse ? 0.24 : 0.08), radius: progressPulse ? 8 : 2, x: 0, y: 0)
                        .animation(.easeInOut(duration: 0.7), value: progressPulse)
                }
            }
            .frame(height: 5)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .onboardingGlassCard(cornerRadius: 30)
        .onChange(of: currentStep) { _, _ in
            progressPulse = true
            Task {
                try? await Task.sleep(for: .milliseconds(260))
                progressPulse = false
            }
        }
    }

    private var stepTransition: AnyTransition {
        .asymmetric(
            insertion: .move(edge: forward ? .trailing : .leading).combined(with: .opacity),
            removal: .move(edge: forward ? .leading : .trailing).combined(with: .opacity)
        )
    }

    private var stepTitle: LocalizedStringKey {
        switch currentStep {
        case 1: "onboarding.basic.title"
        case 2: "onboarding.goal.title"
        case 3: "onboarding.activity.title"
        case 4: "onboarding.health.shortTitle"
        case 5: "onboarding.reminders.title"
        case 6: "onboarding.appearance.shortTitle"
        default: "onboarding.welcome.shortTitle"
        }
    }

    // MARK: - Step Routing

    @ViewBuilder
    private var stepContent: some View {
        switch currentStep {
        case 0:
            OnboardingWelcomeView { advance() }
        case 1:
            OnboardingBasicInfoView(state: state, proceed: advance, goBack: retreat)
        case 2:
            OnboardingGoalView(state: state, proceed: advance, goBack: retreat)
        case 3:
            OnboardingActivityLevelView(state: state, proceed: advance, goBack: retreat)
        case 4:
            OnboardingHealthKitView(proceed: advance, goBack: retreat)
        case 5:
            OnboardingRemindersView(proceed: advance, goBack: retreat)
        case 6:
            OnboardingAppearanceView(state: state, proceed: completeOnboarding, goBack: retreat)
        default:
            EmptyView()
        }
    }

    // MARK: - Navigation

    private func advance() {
        forward = true
        withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
            currentStep = min(currentStep + 1, totalSteps - 1)
        }
    }

    private func retreat() {
        forward = false
        withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
            currentStep = max(currentStep - 1, 0)
        }
    }

    // MARK: - Completion

    private func completeOnboarding() {
        switch mode {
        case .firstRun:
            createInitialData()
            hasCompletedOnboarding = true
        case .editExisting(let profile, let plan, let latestWeight):
            updateExistingData(profile: profile, plan: plan, latestWeight: latestWeight)
            dismiss()
        }
    }

    private func createInitialData() {
        let profile = UserProfile(
            gender: state.gender,
            birthDate: state.birthDate,
            heightCm: state.heightCm,
            activityLevel: state.activityLevel,
            unitSystem: state.unitSystem,
            appearance: state.appearance,
            language: state.language,
            nickname: state.nickname
        )
        modelContext.insert(profile)

        let plan = Plan(
            startDate: Date(),
            duration: state.duration,
            startWeightKg: state.weightKg,
            targetWeightKg: state.targetWeightKg
        )
        modelContext.insert(plan)

        let initialWeight = WeightEntry(date: Date(), weightKg: state.weightKg, source: .manual)
        modelContext.insert(initialWeight)

        appLanguage = state.language == .zhHans ? "zh-Hans" : "en"
        appAppearance = state.appearance == .system ? "" : state.appearance.rawValue
    }

    private func updateExistingData(profile: UserProfile?, plan: Plan?, latestWeight: WeightEntry?) {
        if let profile {
            profile.nickname = state.nickname
            profile.gender = state.gender
            profile.birthDate = state.birthDate
            profile.heightCm = state.heightCm
            profile.activityLevel = state.activityLevel
            profile.unitSystem = state.unitSystem
            profile.appearance = state.appearance
            profile.language = state.language
        } else {
            let profile = UserProfile(
                gender: state.gender,
                birthDate: state.birthDate,
                heightCm: state.heightCm,
                activityLevel: state.activityLevel,
                unitSystem: state.unitSystem,
                appearance: state.appearance,
                language: state.language,
                nickname: state.nickname
            )
            modelContext.insert(profile)
        }

        if let plan {
            plan.duration = state.duration
            plan.targetWeightKg = state.targetWeightKg
        } else {
            let plan = Plan(
                startDate: Date(),
                duration: state.duration,
                startWeightKg: state.weightKg,
                targetWeightKg: state.targetWeightKg
            )
            modelContext.insert(plan)
        }

        if latestWeight == nil || abs((latestWeight?.weightKg ?? 0) - state.weightKg) >= 0.05 {
            let weight = WeightEntry(date: Date(), weightKg: state.weightKg, source: .manual)
            modelContext.insert(weight)
        }

        appLanguage = state.language == .zhHans ? "zh-Hans" : "en"
        appAppearance = state.appearance == .system ? "" : state.appearance.rawValue
        try? modelContext.save()
    }
}
