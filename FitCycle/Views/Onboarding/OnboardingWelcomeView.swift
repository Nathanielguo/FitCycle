import SwiftUI

struct OnboardingWelcomeView: View {
    var proceed: () -> Void

    @State private var appeared = false
    @State private var ringProgress = 0.0

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            VStack(spacing: 28) {
                ZStack {
                    Circle()
                        .stroke(Color(.systemFill), style: StrokeStyle(lineWidth: 18, lineCap: .round))
                        .frame(width: 186, height: 186)

                    Circle()
                        .trim(from: 0, to: ringProgress)
                        .stroke(
                            AngularGradient(
                                colors: [Color("IntakeColor"), Color("MilestoneColor"), Color("BurnColor"), Color("IntakeColor")],
                                center: .center
                            ),
                            style: StrokeStyle(lineWidth: 18, lineCap: .round)
                        )
                        .frame(width: 186, height: 186)
                        .rotationEffect(.degrees(-90))

                    Image(systemName: "figure.run.circle.fill")
                        .font(.system(size: 74, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                        .symbolEffect(.bounce, value: appeared)
                }
                .scaleEffect(appeared ? 1 : 0.86)
                .animation(.spring(response: 0.58, dampingFraction: 0.74), value: appeared)

                VStack(spacing: 8) {
                    Text("FitCycle")
                        .font(.system(size: 44, weight: .bold, design: .rounded))

                    Text("onboarding.welcome.subtitle")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
            }
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 12)

            Spacer()

            VStack(spacing: 12) {
                featureRow(icon: "gift.fill", color: Color("MilestoneColor"), title: "onboarding.welcome.feature.free.title", subtitle: "onboarding.welcome.feature.free.subtitle")
                featureRow(icon: "lock.shield.fill", color: Color("BMIColor"), title: "onboarding.welcome.feature.privacy.title", subtitle: "onboarding.welcome.feature.privacy.subtitle")
                featureRow(icon: "heart.fill", color: Color("BurnColor"), title: "onboarding.welcome.feature.health.title", subtitle: "onboarding.welcome.feature.health.subtitle")
            }
            .padding(.horizontal, 24)
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 18)
            .animation(.easeOut(duration: 0.36).delay(0.14), value: appeared)

            Spacer()

            OnboardingFooter(
                primaryTitle: "onboarding.action.start",
                primaryIcon: "arrow.right",
                primaryAction: proceed,
                secondaryTitle: nil,
                secondaryAction: nil
            )
        }
        .onAppear {
            appeared = true
            withAnimation(.easeOut(duration: 1.0).delay(0.08)) {
                ringProgress = 0.82
            }
        }
    }

    private func featureRow(icon: String, color: Color, title: LocalizedStringKey, subtitle: LocalizedStringKey) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title3.weight(.semibold))
                .foregroundStyle(color)
                .frame(width: 42, height: 42)
                .background(color.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(16)
        .fitCycleCard()
    }
}
