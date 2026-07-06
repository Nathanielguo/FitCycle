import SwiftUI

struct OnboardingAppearanceView: View {
    @Bindable var state: OnboardingState
    var proceed: () -> Void
    var goBack: () -> Void

    @AppStorage("app_language") private var appLanguage = ""
    @AppStorage("app_appearance") private var appAppearance = ""

    var body: some View {
        OnboardingStepScaffold(
            title: "onboarding.appearance.title",
            subtitle: "onboarding.appearance.subtitle",
            icon: "paintpalette.fill",
            tint: Color("MilestoneColor")
        ) {
            sectionCard(title: "onboarding.appearance.mode", icon: "circle.lefthalf.filled") {
                Picker("onboarding.appearance.mode", selection: appearanceBinding) {
                    Text("appearance.system").tag(AppearanceMode.system)
                    Text("appearance.light").tag(AppearanceMode.light)
                    Text("appearance.dark").tag(AppearanceMode.dark)
                }
                .pickerStyle(.segmented)
            }

            sectionCard(title: "onboarding.appearance.language", icon: "globe") {
                Picker("onboarding.appearance.language", selection: languageBinding) {
                    Text("language.zhHans").tag(AppLanguage.zhHans)
                    Text("language.en").tag(AppLanguage.en)
                }
                .pickerStyle(.segmented)
            }

            sectionCard(title: "onboarding.appearance.units", icon: "ruler.fill") {
                Picker("onboarding.appearance.units", selection: $state.unitSystem) {
                    Text("unitSystem.metric").tag(UnitSystem.metric)
                    Text("unitSystem.imperial").tag(UnitSystem.imperial)
                }
                .pickerStyle(.segmented)
            }

            Text("onboarding.appearance.footerNote")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)
        } footer: {
            navigationButtons
        }
    }

    private var navigationButtons: some View {
        OnboardingFooter(
            primaryTitle: "onboarding.action.finish",
            primaryIcon: "checkmark",
            primaryAction: proceed,
            secondaryTitle: "common.back",
            secondaryAction: goBack
        )
    }

    private var appearanceBinding: Binding<AppearanceMode> {
        Binding(
            get: { state.appearance },
            set: { mode in
                state.appearance = mode
                appAppearance = mode == .system ? "" : mode.rawValue
            }
        )
    }

    private var languageBinding: Binding<AppLanguage> {
        Binding(
            get: { state.language },
            set: { language in
                state.language = language
                appLanguage = language == .zhHans ? "zh-Hans" : "en"
            }
        )
    }

    @ViewBuilder
    private func sectionCard<Content: View>(title: LocalizedStringKey, icon: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: icon)
                .font(.headline)
                .padding(.leading, 4)
            OnboardingCard {
                content()
            }
        }
    }
}
