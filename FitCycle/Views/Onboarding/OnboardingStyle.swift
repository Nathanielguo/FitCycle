import SwiftUI

struct OnboardingStepScaffold<Content: View, Footer: View>: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey?
    let icon: String
    let tint: Color
    @ViewBuilder var content: Content
    @ViewBuilder var footer: Footer

    @State private var appeared = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    OnboardingStepHeader(title: title, subtitle: subtitle, icon: icon, tint: tint)
                        .padding(.top, 20)

                    content
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 10)
                .animation(.easeOut(duration: 0.28), value: appeared)
            }
            .mask {
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0),
                        .init(color: .black, location: 0.035),
                        .init(color: .black, location: 0.92),
                        .init(color: .clear, location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }

            footer
        }
        .onAppear { appeared = true }
    }
}

struct OnboardingStepHeader: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey?
    let icon: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 48, height: 48)
                .background(tint.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.largeTitle.bold())

                if let subtitle {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

struct OnboardingFooter: View {
    let primaryTitle: LocalizedStringKey
    let primaryIcon: String?
    var primaryDisabled = false
    let primaryAction: () -> Void
    let secondaryTitle: LocalizedStringKey?
    let secondaryAction: (() -> Void)?

    var body: some View {
        HStack(spacing: 12) {
            if let secondaryTitle, let secondaryAction {
                Button(action: secondaryAction) {
                    Label(secondaryTitle, systemImage: "chevron.left")
                        .labelStyle(.titleAndIcon)
                        .font(.headline)
                        .foregroundStyle(Color.accentColor)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(.thinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(.white.opacity(0.08), lineWidth: 1)
                        }
                }
                .buttonStyle(.plain)
            }

            Button(action: primaryAction) {
                HStack(spacing: 8) {
                    Text(primaryTitle)
                    if let primaryIcon {
                        Image(systemName: primaryIcon)
                    }
                }
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(primaryDisabled ? Color(.systemFill) : Color.accentColor)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .shadow(color: primaryDisabled ? .clear : Color.accentColor.opacity(0.28), radius: 18, x: 0, y: 8)
            }
            .buttonStyle(.plain)
            .disabled(primaryDisabled)
        }
        .padding(12)
        .onboardingGlassCard(cornerRadius: 32)
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .background(alignment: .top) {
            Rectangle()
                .fill(.ultraThinMaterial)
                .frame(height: 96)
                .mask(
                    LinearGradient(
                        colors: [.black, .clear],
                        startPoint: .bottom,
                        endPoint: .top
                    )
                )
                .offset(y: -72)
        }
    }
}

struct OnboardingCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .onboardingGlassCard()
    }
}

struct OnboardingMetricBlock: View {
    let title: String
    let value: String
    let unit: String?
    var tint: Color = .accentColor
    var footnote: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(FitCycleLocalization.string(title))
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack(alignment: .lastTextBaseline, spacing: 4) {
                Text(value)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(tint)
                    .monospacedDigit()
                    .contentTransition(.numericText())

                if let unit {
                    Text(FitCycleLocalization.string(unit))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(tint.opacity(0.8))
                }
            }

            if let footnote {
                Text(FitCycleLocalization.string(footnote))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

struct OnboardingChoiceRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let tint: Color
    let isSelected: Bool

    init(icon: String, title: String, subtitle: String, tint: Color, isSelected: Bool) {
        self.icon = icon
        self.title = title
        self.subtitle = subtitle
        self.tint = tint
        self.isSelected = isSelected
    }

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title3.weight(.semibold))
                .foregroundStyle(isSelected ? .white : tint)
                .frame(width: 40, height: 40)
                .background(isSelected ? .white.opacity(0.18) : tint.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(FitCycleLocalization.string(title))
                    .font(.headline)
                    .foregroundStyle(isSelected ? .white : .primary)
                Text(FitCycleLocalization.string(subtitle))
                    .font(.subheadline)
                    .foregroundStyle(isSelected ? .white.opacity(0.78) : .secondary)
            }

            Spacer()

            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                .font(.title3)
                .foregroundStyle(isSelected ? .white : .secondary.opacity(0.35))
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            if isSelected {
                tint
            } else {
                Color(.secondarySystemGroupedBackground)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(isSelected ? .white.opacity(0.18) : .white.opacity(0.06), lineWidth: 1)
        }
        .shadow(color: isSelected ? tint.opacity(0.28) : .clear, radius: 16, x: 0, y: 8)
        .animation(.spring(response: 0.34, dampingFraction: 0.82), value: isSelected)
    }
}

private struct OnboardingGlassCardModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        content
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(colorScheme == .dark ? .regularMaterial : .thinMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(Color(.secondarySystemGroupedBackground).opacity(colorScheme == .dark ? 0.58 : 0.72))
                    }
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(.white.opacity(colorScheme == .dark ? 0.08 : 0.55), lineWidth: 1)
            }
            .shadow(color: .black.opacity(colorScheme == .dark ? 0.22 : 0.08), radius: 18, x: 0, y: 8)
    }
}

extension View {
    func onboardingGlassCard(cornerRadius: CGFloat = 24) -> some View {
        modifier(OnboardingGlassCardModifier(cornerRadius: cornerRadius))
    }
}
