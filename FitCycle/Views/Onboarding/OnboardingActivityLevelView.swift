import SwiftUI

struct OnboardingActivityLevelView: View {
    @Bindable var state: OnboardingState
    var proceed: () -> Void
    var goBack: () -> Void

    private let engine = CalculationEngine()

    private var estimatedTDEE: Double {
        let bmr = engine.calculateBMR(
            weightKg: state.weightKg,
            heightCm: state.heightCm,
            age: max(state.age, 1),
            gender: state.gender
        )
        return engine.calculateTDEE(
            bmr: bmr, activityLevel: state.activityLevel,
            healthKitActiveEnergy: nil, healthKitRestingEnergy: nil
        )
    }

    private var dailyIntakeLimit: Double {
        let loss = state.weightKg - state.targetWeightKg
        guard loss > 0, state.duration.days > 0 else { return estimatedTDEE }
        let deficit = (loss * 7700) / Double(state.duration.days)
        let genderMin: Double = state.gender == .male ? 1500 : 1200
        return max(estimatedTDEE - deficit, genderMin)
    }

    var body: some View {
        OnboardingStepScaffold(
            title: "onboarding.activity.title",
            subtitle: "onboarding.activity.subtitle",
            icon: "figure.run",
            tint: Color("BurnColor")
        ) {
            VStack(spacing: 12) {
                ForEach(ActivityLevel.allCases, id: \.self) { level in
                    activityCard(level)
                }
            }

            OnboardingCard {
                HStack(spacing: 18) {
                    OnboardingMetricBlock(
                        title: "onboarding.activity.tdee",
                        value: String(format: "%.0f", estimatedTDEE),
                        unit: "unit.kcalPerDay",
                        tint: Color("BurnColor"),
                        footnote: "onboarding.activity.tdee.footnote"
                    )

                    Spacer()

                    OnboardingMetricBlock(
                        title: "onboarding.activity.intakeLimit",
                        value: String(format: "%.0f", dailyIntakeLimit),
                        unit: "unit.kcalPerDay",
                        tint: Color.accentColor,
                        footnote: "onboarding.activity.intakeLimit.footnote"
                    )
                }
            }
            .animation(.easeInOut(duration: 0.22), value: state.activityLevel)
        } footer: {
            navigationButtons
        }
    }

    private func activityCard(_ level: ActivityLevel) -> some View {
        Button { state.activityLevel = level } label: {
            OnboardingChoiceRow(
                icon: level.icon,
                title: level.title,
                subtitle: level.subtitle,
                tint: Color("BurnColor"),
                isSelected: state.activityLevel == level
            )
        }
        .buttonStyle(.plain)
    }

    private var navigationButtons: some View {
        OnboardingFooter(
            primaryTitle: "common.next",
            primaryIcon: "arrow.right",
            primaryAction: proceed,
            secondaryTitle: "common.back",
            secondaryAction: goBack
        )
    }
}

// MARK: - ActivityLevel display helpers
private extension ActivityLevel {
    var title: String {
        switch self {
        case .sedentary: return "activity.sedentary.title"
        case .light:     return "activity.light.title"
        case .moderate:  return "activity.moderate.title"
        case .active:    return "activity.active.title"
        }
    }

    var subtitle: String {
        switch self {
        case .sedentary: return "activity.sedentary.subtitle"
        case .light:     return "activity.light.subtitle"
        case .moderate:  return "activity.moderate.subtitle"
        case .active:    return "activity.active.subtitle"
        }
    }

    var icon: String {
        switch self {
        case .sedentary: return "chair.lounge.fill"
        case .light:     return "figure.walk"
        case .moderate:  return "figure.run"
        case .active:    return "figure.highintensity.intervaltraining"
        }
    }
}
