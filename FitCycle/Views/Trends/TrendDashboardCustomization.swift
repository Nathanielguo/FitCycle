import SwiftUI

enum TrendDashboardScope: String {
    case month
    case cycle
    case overall

    var orderKey: String { "trend.dashboard.\(rawValue).order" }
    var hiddenKey: String { "trend.dashboard.\(rawValue).hidden" }
}

struct TrendDashboardItem: Identifiable {
    let id: String
    let title: String
    let systemImage: String
    let tint: Color

    var displayTitle: String {
        FitCycleLocalization.string(title)
    }
}

enum TrendDashboardPreferences {
    static func order(for scope: TrendDashboardScope, defaults: [String]) -> [String] {
        let saved = UserDefaults.standard.stringArray(forKey: scope.orderKey) ?? []
        let validSaved = saved.filter { defaults.contains($0) }
        let missing = defaults.filter { !validSaved.contains($0) }
        return validSaved + missing
    }

    static func removed(for scope: TrendDashboardScope, defaults: [String]) -> Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: scope.hiddenKey)?.filter { defaults.contains($0) } ?? [])
    }

    static func save(scope: TrendDashboardScope, order: [String], removed: Set<String>) {
        UserDefaults.standard.set(order, forKey: scope.orderKey)
        UserDefaults.standard.set(Array(removed), forKey: scope.hiddenKey)
    }

    static func reset(scope: TrendDashboardScope) {
        UserDefaults.standard.removeObject(forKey: scope.orderKey)
        UserDefaults.standard.removeObject(forKey: scope.hiddenKey)
    }
}

struct TrendDashboardEditableCard<Content: View>: View {
    let item: TrendDashboardItem
    let isEditing: Bool
    let canRemove: Bool
    let onRemove: () -> Void
    let onDropItem: (String, String) -> Void
    @ViewBuilder let content: () -> Content

    @State private var jiggle = false

    var body: some View {
        editableContent
            .animation(
                isEditing ? .easeInOut(duration: 0.14).repeatForever(autoreverses: true) : .default,
                value: jiggle
            )
            .onAppear { jiggle = isEditing }
            .onChange(of: isEditing) { _, editing in
                jiggle = editing
            }
    }

    @ViewBuilder
    private var editableContent: some View {
        let base = content()
            .scaleEffect(isEditing ? 0.992 : 1)
            .rotationEffect(.degrees(isEditing && jiggle ? 0.55 : isEditing ? -0.55 : 0))
            .offset(x: isEditing && jiggle ? 0.5 : isEditing ? -0.5 : 0)
            .overlay(alignment: .topTrailing) {
                if isEditing {
                    Button(action: onRemove) {
                        Image(systemName: "minus")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(canRemove ? .primary : .secondary)
                            .frame(width: 32, height: 32)
                            .background(.thinMaterial, in: Circle())
                    }
                    .disabled(!canRemove)
                    .accessibilityLabel(FitCycleLocalization.string("删除卡片"))
                    .padding(10)
                }
            }

        if isEditing {
            base
                .draggable(item.id) {
                    Color.clear.frame(width: 1, height: 1)
                }
                .dropDestination(for: String.self) { dropped, _ in
                    guard let dragged = dropped.first else { return false }
                    onDropItem(dragged, item.id)
                    return true
                }
        } else {
            base
        }
    }
}

struct TrendDashboardEditButton: View {
    let isEditing: Bool
    let onEdit: () -> Void
    let onReset: () -> Void

    var body: some View {
        VStack(spacing: FitCycleLayout.sectionTitleSpacing) {
            Button(action: onEdit) {
                Label(isEditing ? FitCycleLocalization.string("完成编辑") : FitCycleLocalization.string("编辑卡片"), systemImage: isEditing ? "checkmark.circle.fill" : "slider.horizontal.3")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .fitCycleGlassPanel(cornerRadius: FitCycleLayout.cardRadius)
            .fitCyclePressableCard()

            if isEditing {
                Button(action: onReset) {
                    Label(FitCycleLocalization.string("恢复默认排序"), systemImage: "arrow.counterclockwise")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.bordered)
            }
        }
    }
}

struct TrendDashboardAddSection: View {
    let items: [TrendDashboardItem]
    let onAdd: (String) -> Void

    var body: some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: FitCycleLayout.sectionTitleSpacing) {
                Text(FitCycleLocalization.string("添加卡片"))
                    .font(.headline)

                VStack(spacing: 0) {
                    ForEach(items) { item in
                        Button {
                            onAdd(item.id)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: item.systemImage)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(item.tint)
                                    .frame(width: 32, height: 32)
                                    .background(item.tint.opacity(0.14), in: Circle())

                                Text(item.displayTitle)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)

                                Spacer()

                                Image(systemName: "plus.circle.fill")
                                    .font(.title3.weight(.semibold))
                                    .foregroundStyle(item.tint)
                            }
                            .padding(.vertical, 12)
                        }
                        .buttonStyle(.plain)

                        if item.id != items.last?.id {
                            Divider().padding(.leading, 44)
                        }
                    }
                }
                .padding(.horizontal, FitCycleLayout.cardPadding)
                .padding(.vertical, 4)
                .fitCycleCard()
            }
        }
    }
}
