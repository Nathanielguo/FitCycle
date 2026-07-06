import SwiftUI

struct OnboardingRemindersView: View {
    var proceed: () -> Void
    var goBack: () -> Void

    var body: some View {
        OnboardingStepScaffold(
            title: "onboarding.reminders.title",
            subtitle: "onboarding.reminders.subtitle",
            icon: "bell.badge.fill",
            tint: Color("MilestoneColor")
        ) {
            RemindersFormView()
        } footer: {
            navigationButtons
        }
    }

    private var navigationButtons: some View {
        OnboardingFooter(
            primaryTitle: "common.next",
            primaryIcon: "arrow.right",
            primaryAction: {
                Task {
                    _ = await NotificationService.shared.requestAuthorization()
                    await NotificationService.shared.scheduleAllReminders()
                }
                proceed()
            },
            secondaryTitle: "common.back",
            secondaryAction: goBack
        )
    }
}
