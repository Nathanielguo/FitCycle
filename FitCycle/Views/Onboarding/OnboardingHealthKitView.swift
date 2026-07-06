import SwiftUI

struct OnboardingHealthKitView: View {
    var proceed: () -> Void
    var goBack: () -> Void

    @State private var requested = false
    @State private var isRequesting = false
    @AppStorage("healthKitRequested") private var healthKitRequested = false

    private let readItems: [(String, LocalizedStringKey, LocalizedStringKey)] = [
        ("scalemass.fill", "onboarding.health.read.weight.title", "onboarding.health.read.weight.subtitle"),
        ("flame.fill", "onboarding.health.read.energy.title", "onboarding.health.read.energy.subtitle"),
        ("figure.walk", "onboarding.health.read.activity.title", "onboarding.health.read.activity.subtitle"),
        ("bed.double.fill", "onboarding.health.read.sleep.title", "onboarding.health.read.sleep.subtitle"),
        ("heart.fill", "onboarding.health.read.heart.title", "onboarding.health.read.heart.subtitle"),
        ("lungs.fill", "onboarding.health.read.vo2.title", "onboarding.health.read.vo2.subtitle"),
        ("fork.knife", "onboarding.health.read.nutrition.title", "onboarding.health.read.nutrition.subtitle"),
    ]

    private let writeItems: [(String, LocalizedStringKey, LocalizedStringKey)] = [
        ("scalemass.fill", "onboarding.health.write.weight.title", "onboarding.health.write.weight.subtitle"),
        ("fork.knife", "onboarding.health.write.nutrition.title", "onboarding.health.write.nutrition.subtitle"),
    ]

    private let modeItems: [(String, LocalizedStringKey, LocalizedStringKey, Color)] = [
        ("applewatch.radiowaves.left.and.right", "onboarding.health.mode.live.title", "onboarding.health.mode.live.subtitle", Color("IntakeColor")),
        ("iphone.gen3", "onboarding.health.mode.partial.title", "onboarding.health.mode.partial.subtitle", Color("TrendBlueColor")),
        ("square.and.pencil", "onboarding.health.mode.manual.title", "onboarding.health.mode.manual.subtitle", Color("TrendOrangeColor")),
    ]

    var body: some View {
        OnboardingStepScaffold(
            title: "onboarding.health.title",
            subtitle: "onboarding.health.subtitle",
            icon: "heart.fill",
            tint: Color("BurnColor")
        ) {
            modeSection
            permissionSection(title: "onboarding.health.readSection", titleIcon: "arrow.down.heart.fill", items: readItems, tint: Color("BurnColor"))
            permissionSection(title: "onboarding.health.writeSection", titleIcon: "arrow.up.heart.fill", items: writeItems, tint: Color("IntakeColor"))

            Text("onboarding.health.privacyNote")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)
        } footer: {
            VStack(spacing: 12) {
                Button(action: handleAuthorize) {
                    Group {
                        if isRequesting {
                            ProgressView().tint(.white)
                        } else if requested {
                            Label("onboarding.health.authorized", systemImage: "checkmark.circle.fill")
                        } else {
                            Label("onboarding.health.authorize", systemImage: "heart.fill")
                        }
                    }
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(requested ? Color("IntakeColor") : Color.accentColor)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(isRequesting)

                Button(action: proceed) {
                    Text("onboarding.health.skip")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 12) {
                    Button(action: goBack) {
                        Text("common.back")
                            .font(.headline)
                            .foregroundStyle(Color.accentColor)
                    }
                    Spacer()
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 34)
            .padding(.top, 10)
            .background(.regularMaterial)
        }
    }

    private var modeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("onboarding.health.modeSection", systemImage: "slider.horizontal.3")
                .font(.headline)
                .padding(.leading, 4)

            VStack(spacing: 0) {
                ForEach(Array(modeItems.enumerated()), id: \.offset) { idx, item in
                    HStack(spacing: 14) {
                        Image(systemName: item.0)
                            .foregroundStyle(item.3)
                            .frame(width: 36, height: 36)
                            .background(item.3.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.1).font(.subheadline.weight(.medium))
                            Text(item.2).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .padding()
                    if idx < modeItems.count - 1 {
                        Divider().padding(.leading, 66)
                    }
                }
            }
            .fitCycleCard()
        }
    }

    private func handleAuthorize() {
        guard !isRequesting else { return }
        isRequesting = true
        Task {
            try? await HealthKitService.shared.requestAuthorization()
            healthKitRequested = true
            requested = true
            isRequesting = false
            proceed()
        }
    }

    private func permissionSection(
        title: LocalizedStringKey,
        titleIcon: String,
        items: [(String, LocalizedStringKey, LocalizedStringKey)],
        tint: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: titleIcon)
                .font(.headline)
                .padding(.leading, 4)
            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.offset) { idx, item in
                    HStack(spacing: 14) {
                        Image(systemName: item.0)
                            .foregroundStyle(tint)
                            .frame(width: 36, height: 36)
                            .background(tint.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.1).font(.subheadline.weight(.medium))
                            Text(item.2).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .padding()
                    if idx < items.count - 1 {
                        Divider().padding(.leading, 66)
                    }
                }
            }
            .fitCycleCard()
        }
    }
}
