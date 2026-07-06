import SwiftUI

struct OnboardingBasicInfoView: View {
    @Bindable var state: OnboardingState
    var proceed: () -> Void
    var goBack: () -> Void

    private var canProceed: Bool {
        state.heightCm >= 100 && state.weightKg >= 30
    }

    var body: some View {
        OnboardingStepScaffold(
            title: "onboarding.basic.title",
            subtitle: "onboarding.basic.subtitle",
            icon: "person.crop.circle.fill",
            tint: Color("BMIColor")
        ) {
            OnboardingCard {
                VStack(alignment: .leading, spacing: 10) {
                    Label("onboarding.basic.nickname", systemImage: "text.quote")
                        .font(.headline)
                    TextField("onboarding.basic.nickname.placeholder", text: $state.nickname)
                        .submitLabel(.done)
                        .textFieldStyle(.plain)
                }
            }

            OnboardingCard {
                VStack(alignment: .leading, spacing: 10) {
                    Label("onboarding.basic.gender", systemImage: "person.2.fill")
                        .font(.headline)
                    Picker("onboarding.basic.gender", selection: $state.gender) {
                        Text("onboarding.basic.gender.male").tag(Gender.male)
                        Text("onboarding.basic.gender.female").tag(Gender.female)
                    }
                    .pickerStyle(.segmented)
                }
            }

            OnboardingCard {
                DatePicker(
                    "onboarding.basic.birthDate",
                    selection: $state.birthDate,
                    in: birthDateRange,
                    displayedComponents: .date
                )
                .font(.headline)
            }

            HStack(spacing: 12) {
                measurementCard(
                    title: "onboarding.basic.height",
                    value: $state.heightCm,
                    placeholder: "170",
                    range: 100...220,
                    unit: "cm",
                    tint: Color("BMIColor")
                )

                measurementCard(
                    title: "onboarding.basic.currentWeight",
                    value: $state.weightKg,
                    placeholder: "70.0",
                    range: 30...200,
                    unit: "kg",
                    tint: Color("WeightColor")
                )
            }
        } footer: {
            navigationButtons
        }
    }

    // MARK: - Helpers

    private var birthDateRange: ClosedRange<Date> {
        let minDate = Calendar.current.date(byAdding: .year, value: -120, to: Date()) ?? Date()
        let maxDate = Calendar.current.date(byAdding: .year, value: -10, to: Date()) ?? Date()
        return minDate...maxDate
    }

    private var navigationButtons: some View {
        OnboardingFooter(
            primaryTitle: "common.next",
            primaryIcon: "arrow.right",
            primaryDisabled: !canProceed,
            primaryAction: proceed,
            secondaryTitle: "common.back",
            secondaryAction: goBack
        )
    }

    private func measurementCard(
        title: LocalizedStringKey,
        value: Binding<Double>,
        placeholder: String,
        range: ClosedRange<Double>,
        unit: String,
        tint: Color
    ) -> some View {
        OnboardingCard {
            VStack(alignment: .leading, spacing: 10) {
                Text(title)
                    .font(.headline)

                HStack(alignment: .lastTextBaseline, spacing: 4) {
                    TextField(placeholder, value: value, format: .number)
                        .keyboardType(.decimalPad)
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundStyle(tint)
                        .monospacedDigit()
                    Text(unit)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(tint.opacity(0.8))
                }

                Stepper("", value: value, in: range, step: 0.5)
                    .labelsHidden()
            }
        }
    }
}
