import SwiftUI

struct OnboardingGoalView: View {
    @Bindable var state: OnboardingState
    var proceed: () -> Void
    var goBack: () -> Void

    @State private var showBMIAlert = false

    private let engine = CalculationEngine()

    // MARK: - Validation

    private var validationResult: PlanValidationResult? {
        guard state.targetWeightKg > 0, state.weightKg > 0, state.heightCm > 0,
              state.targetWeightKg < state.weightKg else { return nil }
        let bmr = engine.calculateBMR(
            weightKg: state.weightKg, heightCm: state.heightCm,
            age: max(state.age, 1), gender: state.gender
        )
        let tdee = engine.calculateTDEE(
            bmr: bmr, activityLevel: .sedentary,
            healthKitActiveEnergy: nil, healthKitRestingEnergy: nil
        )
        return engine.validatePlan(
            currentWeightKg: state.weightKg,
            targetWeightKg: state.targetWeightKg,
            heightCm: state.heightCm,
            age: state.age,
            gender: state.gender,
            durationDays: state.duration.days,
            tdee: tdee
        )
    }

    private var weeklyLossKg: Double {
        let weeks = Double(state.duration.days) / 7.0
        return weeks > 0 ? (state.weightKg - state.targetWeightKg) / weeks : 0
    }

    private var weeklyLossPercent: Double {
        state.weightKg > 0 ? weeklyLossKg / state.weightKg * 100 : 0
    }

    private var dailyDeficit: Double {
        let loss = state.weightKg - state.targetWeightKg
        guard loss > 0, state.duration.days > 0 else { return 0 }
        return (loss * 7700) / Double(state.duration.days)
    }

    private var canAttemptProceed: Bool {
        state.targetWeightKg > 0 && state.targetWeightKg < state.weightKg
    }

    private var isBlocked: Bool {
        switch validationResult {
        case .invalidAge, .excessiveWeeklyLoss: return true
        default: return false
        }
    }

    // MARK: - Body

    var body: some View {
        OnboardingStepScaffold(
            title: "onboarding.goal.title",
            subtitle: "onboarding.goal.subtitle",
            icon: "target",
            tint: Color("WeightColor")
        ) {
            OnboardingCard {
                VStack(alignment: .leading, spacing: 10) {
                    Label("onboarding.goal.targetWeight", systemImage: "scalemass.fill")
                        .font(.headline)
                    HStack(alignment: .lastTextBaseline, spacing: 4) {
                        TextField("65.0", value: $state.targetWeightKg, format: .number)
                            .keyboardType(.decimalPad)
                            .font(.system(size: 42, weight: .bold, design: .rounded))
                            .foregroundStyle(Color("WeightColor"))
                            .monospacedDigit()
                        Text("kg")
                            .font(.title3.weight(.medium))
                            .foregroundStyle(Color("WeightColor").opacity(0.8))
                    }
                    Stepper("", value: $state.targetWeightKg, in: 30...200, step: 0.5)
                        .labelsHidden()
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                Label("onboarding.goal.duration", systemImage: "calendar")
                    .font(.headline)
                    .padding(.leading, 4)
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(PlanDuration.allCases, id: \.self) { d in
                        durationButton(d)
                    }
                }
            }

            validationFeedback

            if canAttemptProceed {
                OnboardingCard {
                    HStack(spacing: 18) {
                        OnboardingMetricBlock(
                            title: "onboarding.goal.weeklyLoss",
                            value: String(format: "%.2f", weeklyLossKg),
                            unit: "kg",
                            tint: Color("WeightColor"),
                            footnote: String(format: FitCycleLocalization.string("onboarding.goal.weeklyLoss.footnote.format"), weeklyLossPercent)
                        )
                        Spacer()
                        OnboardingMetricBlock(
                            title: "onboarding.goal.dailyDeficit",
                            value: String(format: "%.0f", dailyDeficit),
                            unit: "kcal",
                            tint: Color("IntakeColor"),
                            footnote: "onboarding.goal.dailyDeficit.footnote"
                        )
                    }
                }
            }
        } footer: {
            navigationButtons
        }
        .alert("onboarding.goal.bmiAlert.title", isPresented: $showBMIAlert) {
            Button("onboarding.goal.bmiAlert.continue") {
                state.bmiAlertConfirmed = true
                proceed()
            }
            Button("onboarding.goal.bmiAlert.reset", role: .cancel) {}
        } message: {
            Text("onboarding.goal.bmiAlert.message")
        }
    }

    // MARK: - Validation Feedback

    @ViewBuilder
    private var validationFeedback: some View {
        switch validationResult {
        case .invalidAge:
            warningBanner(
                icon: "person.fill.xmark",
                color: .red,
                text: "onboarding.goal.warning.age"
            )

        case .invalidBMI(let bmi):
            warningBanner(
                icon: "exclamationmark.triangle.fill",
                color: .orange,
                text: String(format: FitCycleLocalization.string("onboarding.goal.warning.bmi.format"), bmi)
            )

        case .excessiveWeeklyLoss(let percent, _):
            VStack(spacing: 10) {
                warningBanner(
                    icon: "exclamationmark.triangle.fill",
                    color: .orange,
                    text: String(format: FitCycleLocalization.string("onboarding.goal.warning.weeklyLoss.format"), percent)
                )
                Button(action: autoExtendDuration) {
                    Label("onboarding.goal.autoExtend", systemImage: "calendar.badge.plus")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Color.accentColor)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .fitCycleCard()
                }
            }

        case .valid(let adjusted):
            OnboardingCard {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("onboarding.goal.estimatedDailyDeficit")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(String(format: FitCycleLocalization.string("onboarding.goal.estimatedDailyDeficit.value.format"), dailyDeficit))
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(Color.accentColor)
                    }
                    Spacer()
                    if adjusted != nil {
                        Label("onboarding.goal.adjustedFloor", systemImage: "checkmark.shield.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

        case nil:
            EmptyView()
        }
    }

    // MARK: - Helpers

    private func durationButton(_ d: PlanDuration) -> some View {
        Button { state.duration = d } label: {
            Text(d.label)
                .font(.subheadline.weight(.medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(state.duration == d ? Color.accentColor : Color(.secondarySystemGroupedBackground))
                .foregroundStyle(state.duration == d ? Color.white : Color.primary)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .animation(.spring(response: 0.3, dampingFraction: 0.8), value: state.duration)
        }
        .buttonStyle(.plain)
    }

    private func warningBanner(icon: String, color: Color, text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(color)
            Text(FitCycleLocalization.string(text))
                .font(.subheadline)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func autoExtendDuration() {
        let loss = state.weightKg - state.targetWeightKg
        guard loss > 0, state.weightKg > 0 else { return }
        let minWeeks = (loss / state.weightKg / 0.015)
        let minDays = minWeeks * 7
        state.duration = PlanDuration.allCases.first { Double($0.days) >= minDays } ?? .m12
    }

    private var navigationButtons: some View {
        OnboardingFooter(
            primaryTitle: "common.next",
            primaryIcon: "arrow.right",
            primaryDisabled: !canAttemptProceed || isBlocked,
            primaryAction: handleProceed,
            secondaryTitle: "common.back",
            secondaryAction: goBack
        )
    }

    private func handleProceed() {
        if case .invalidBMI = validationResult, !state.bmiAlertConfirmed {
            showBMIAlert = true
        } else {
            proceed()
        }
    }
}

// MARK: - PlanDuration display label
private extension PlanDuration {
    var label: String {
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
