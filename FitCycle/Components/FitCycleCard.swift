import SwiftUI

enum FitCycleLayout {
    static let cardRadius: CGFloat = 24
    static let emphasizedCardRadius: CGFloat = 28
    static let pageHorizontalPadding: CGFloat = 16
    static let cardPadding: CGFloat = 20
    static let compactCardPadding: CGFloat = 16
    static let emphasizedCardPadding: CGFloat = 22
    static let cardVerticalSpacing: CGFloat = 16
    static let sectionSpacing: CGFloat = 24
    static let sectionTitleSpacing: CGFloat = 10
    static let pageVerticalPadding: CGFloat = 12
    static let metricGridSpacing: CGFloat = 12
    static let summaryIconSize: CGFloat = 52
    static let summaryIconFontSize: CGFloat = 26
    static let profileListRowInsets = EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16)
    static let pillHorizontalPadding: CGFloat = 10
    static let pillVerticalPadding: CGFloat = 7
    static let insetPanelRadius: CGFloat = 18
}

enum FitCycleTypography {
    static let pageTitle: Font = .largeTitle.weight(.bold)
    static let sectionTitle: Font = .headline
    static let cardTitle: Font = .headline
    static let cardSubtitle: Font = .subheadline
    static let primaryMetric: Font = .system(.largeTitle, design: .rounded, weight: .bold)
    static let metricUnit: Font = .title3.weight(.medium)
    static let body: Font = .body
    static let caption: Font = .caption
    static let statusPill: Font = .caption.weight(.semibold)
}

struct FitCyclePressableCardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.smooth(duration: 0.16), value: configuration.isPressed)
    }
}

struct ToolbarGlassChip<Content: View>: View {
    var horizontalPadding: CGFloat = 14
    var verticalPadding: CGFloat = 9
    @ViewBuilder let content: () -> Content

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        content()
            .padding(.horizontal, horizontalPadding)
            .padding(.vertical, verticalPadding)
            .background {
                Capsule()
                    .fill(colorScheme == .dark ? Color(.secondarySystemBackground) : Color(.secondarySystemGroupedBackground))
                    .opacity(colorScheme == .dark ? 0.86 : 0.92)
            }
            .overlay {
                Capsule()
                    .stroke(.white.opacity(colorScheme == .dark ? 0.16 : 0.50), lineWidth: 1)
            }
            .shadow(color: .black.opacity(colorScheme == .dark ? 0.18 : 0.08), radius: 10, x: 0, y: 5)
            .contentShape(Capsule())
    }
}

private struct FitCycleCardModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        if colorScheme == .dark {
            content
                .background(.regularMaterial)
                .clipShape(RoundedRectangle(cornerRadius: FitCycleLayout.cardRadius, style: .continuous))
        } else {
            content
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: FitCycleLayout.cardRadius, style: .continuous))
                .shadow(color: .black.opacity(0.06), radius: 2, x: 0, y: 1)
        }
    }
}

private struct FitCycleMetricCardModifier: ViewModifier {
    let tint: Color
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .background {
                RoundedRectangle(cornerRadius: FitCycleLayout.emphasizedCardRadius, style: .continuous)
                    .fill(colorScheme == .dark ? .regularMaterial : .thinMaterial)
                    .overlay(alignment: .topLeading) {
                        Circle()
                            .fill(tint.opacity(colorScheme == .dark ? 0.20 : 0.14))
                            .frame(width: 160, height: 160)
                            .blur(radius: 40)
                            .offset(x: -56, y: -70)
                    }
                    .overlay(alignment: .bottomTrailing) {
                        Circle()
                            .fill(tint.opacity(colorScheme == .dark ? 0.12 : 0.08))
                            .frame(width: 140, height: 140)
                            .blur(radius: 42)
                            .offset(x: 52, y: 56)
                    }
            }
            .clipShape(RoundedRectangle(cornerRadius: FitCycleLayout.emphasizedCardRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: FitCycleLayout.emphasizedCardRadius, style: .continuous)
                    .stroke(.white.opacity(colorScheme == .dark ? 0.10 : 0.45), lineWidth: 1)
            }
            .shadow(color: .black.opacity(colorScheme == .dark ? 0.18 : 0.08), radius: 14, x: 0, y: 8)
            .shadow(color: tint.opacity(colorScheme == .dark ? 0.10 : 0.08), radius: 18, x: 0, y: 10)
    }
}

private struct FitCycleGlassCapsuleModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial, in: Capsule())
            .overlay {
                Capsule()
                    .stroke(.white.opacity(colorScheme == .dark ? 0.14 : 0.42), lineWidth: 1)
            }
            .shadow(color: .black.opacity(colorScheme == .dark ? 0.18 : 0.08), radius: 14, x: 0, y: 8)
    }
}

private struct FitCycleGlassPanelModifier: ViewModifier {
    let cornerRadius: CGFloat
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .background(colorScheme == .dark ? .regularMaterial : .thinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(.white.opacity(colorScheme == .dark ? 0.12 : 0.36), lineWidth: 1)
            }
            .shadow(color: .black.opacity(colorScheme == .dark ? 0.16 : 0.07), radius: 12, x: 0, y: 7)
    }
}

private struct FitCycleInteractiveGlowCardModifier: ViewModifier {
    let tint: Color
    let cornerRadius: CGFloat
    @GestureState private var isPressed = false
    @State private var sweepActive = false
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .scaleEffect(isPressed ? 0.986 : 1)
            .brightness(isPressed ? (colorScheme == .dark ? 0.035 : 0.018) : 0)
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(tint.opacity(isPressed ? 0.60 : 0), lineWidth: isPressed ? 1.5 : 0)
                    .shadow(color: tint.opacity(isPressed ? 0.34 : 0), radius: isPressed ? 18 : 0, x: 0, y: 0)
            }
            .overlay {
                GeometryReader { proxy in
                    let width = max(proxy.size.width, 1)
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    .white.opacity(0),
                                    .white.opacity(colorScheme == .dark ? 0.22 : 0.36),
                                    tint.opacity(colorScheme == .dark ? 0.14 : 0.20),
                                    .white.opacity(0)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: width * 0.34)
                        .rotationEffect(.degrees(18))
                        .offset(x: sweepActive ? width * 1.12 : -width * 0.46, y: -proxy.size.height * 0.10)
                        .opacity(isPressed ? 1 : 0)
                        .blur(radius: 1.5)
                }
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .allowsHitTesting(false)
            }
            .animation(.spring(response: 0.24, dampingFraction: 0.78), value: isPressed)
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .updating($isPressed) { _, state, _ in
                        state = true
                    }
            )
            .onChange(of: isPressed) { _, pressed in
                guard pressed else { return }
                sweepActive = false
                withAnimation(.easeOut(duration: 0.62)) {
                    sweepActive = true
                }
            }
    }
}

extension View {
    /// Standard card container using the shared FitCycle card radius.
    /// Light mode: solid system background + subtle shadow.
    /// Dark mode: regularMaterial frosted glass.
    func fitCycleCard() -> some View {
        modifier(FitCycleCardModifier())
    }

    /// Emphasized glass card used by Today dashboard metric cards.
    /// Keeps supporting cards visually aligned with the Today hero without duplicating its hierarchy.
    func fitCycleMetricCard(tint: Color) -> some View {
        modifier(FitCycleMetricCardModifier(tint: tint))
    }

    /// Compact Liquid Glass capsule for date chips, toolbar controls, and floating actions.
    func fitCycleGlassCapsule() -> some View {
        modifier(FitCycleGlassCapsuleModifier())
    }

    /// Compact Liquid Glass panel for inline controls that need a rounded rectangle shape.
    func fitCycleGlassPanel(cornerRadius: CGFloat = FitCycleLayout.insetPanelRadius) -> some View {
        modifier(FitCycleGlassPanelModifier(cornerRadius: cornerRadius))
    }

    /// Adds Health-guidance-style press feedback: slight compression, edge glow, and sweep light.
    func fitCycleInteractiveGlowCard(tint: Color, cornerRadius: CGFloat = FitCycleLayout.emphasizedCardRadius) -> some View {
        modifier(FitCycleInteractiveGlowCardModifier(tint: tint, cornerRadius: cornerRadius))
    }

    /// Light iOS-style press feedback for tappable cards and rows.
    func fitCyclePressableCard() -> some View {
        buttonStyle(FitCyclePressableCardButtonStyle())
    }

    /// Standard Trends-page card content frame.
    /// Keeps all metric cards visually aligned while preserving the shared card surface.
    func fitCycleTrendCardFrame(height: CGFloat = 166, alignment: Alignment = .topLeading) -> some View {
        padding(FitCycleLayout.compactCardPadding)
            .frame(
                maxWidth: .infinity,
                minHeight: height,
                maxHeight: height,
                alignment: alignment
            )
    }

    /// Standard Trends-page card: compact padding, full width, fixed metric height.
    func fitCycleTrendCard(height: CGFloat = 166, alignment: Alignment = .topLeading) -> some View {
        fitCycleTrendCardFrame(height: height, alignment: alignment)
            .fitCycleCard()
    }

    /// Fills the space below a Trends card title and centers its content vertically.
    func fitCycleTrendCardContent() -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    /// Compact title treatment for fixed-height cards.
    /// English labels can be much longer than Chinese, so titles may wrap once without resizing the card.
    func fitCycleCardTitle() -> some View {
        font(.subheadline.weight(.semibold))
            .lineLimit(2)
            .minimumScaleFactor(0.78)
            .allowsTightening(true)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Compact supporting text for dense rows and pills.
    func fitCycleCompactText(lines: Int = 2, minimumScale: CGFloat = 0.78) -> some View {
        lineLimit(lines)
            .minimumScaleFactor(minimumScale)
            .allowsTightening(true)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// Standard Profile-page summary row height.
    /// Keeps the body profile, current plan, and achievement summary cards aligned.
    func fitCycleProfileSummaryFrame() -> some View {
        frame(maxWidth: .infinity, minHeight: 80, maxHeight: 80, alignment: .center)
    }
}

// MARK: - Shared metric elements

struct FitCycleMetricHeader: View {
    let title: LocalizedStringKey
    let systemImage: String
    let tint: Color

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: systemImage)
                .foregroundStyle(tint)
            Text(title)
                .fitCycleCardTitle()
        }
    }
}

struct FitCycleMetricValue: View {
    let value: String
    let unit: String
    let tint: Color
    var valueSize: CGFloat = 44

    var body: some View {
        HStack(alignment: .lastTextBaseline, spacing: 4) {
            Text(value)
                .font(.system(size: valueSize, weight: .bold, design: .rounded))
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.62)
                .allowsTightening(true)
                .monospacedDigit()
                .contentTransition(.numericText())
                .animation(.snappy(duration: 0.28), value: value)
            Text(unit)
                .font(FitCycleTypography.metricUnit)
                .foregroundStyle(tint.opacity(0.8))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
    }
}

struct FitCycleInsightEmptyState: View {
    let systemImage: String
    let title: String
    let message: String
    var tint: Color = Color.accentColor

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: systemImage)
                .font(.title3.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 34, height: 34)
                .background(tint.opacity(0.12), in: Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(FitCycleLocalization.string(title))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(FitCycleLocalization.string(message))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Shared progress bar

/// Unified progress bar used across all Today-page cards.
/// 8pt height, rounded capsule ends, animates with surrounding withAnimation context.
struct FitCycleProgressBar: View {
    let value: Double   // 0...1
    let tint: Color

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color(.systemFill)).frame(height: 8)
                Capsule()
                    .fill(tint)
                    .frame(width: geo.size.width * min(max(value, 0), 1.0), height: 8)
            }
        }
        .frame(height: 8)
    }
}
