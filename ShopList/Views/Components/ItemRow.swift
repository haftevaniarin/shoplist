import SwiftUI

struct RoundCheckbox: View {
    var checked: Bool
    var ink: Color = Theme.primary
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var diameter = 32.0

    var body: some View {
        ZStack {
            Circle().fill(checked ? Theme.success : Theme.surface)
            Circle().strokeBorder(checked ? Theme.successText : ink, lineWidth: 2)
            Image(systemName: "checkmark")
                .font(.system(.body, design: .rounded, weight: .bold))
                .foregroundStyle(Theme.successText)
                .opacity(checked ? 1 : 0)
                .symbolEffect(.bounce, options: .speed(2), value: reduceMotion ? false : checked)
        }
        .frame(width: diameter, height: diameter)
        .animation(Theme.animation(reduceMotion: reduceMotion), value: checked)
        .accessibilityHidden(true)
    }
}

struct ItemRow: View {
    let item: ShoppingItem
    var imported = false
    let onToggle: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false
    private var palette: Theme.CategoryPalette { Theme.category(item.itemCategory) }

    var body: some View {
        HStack(spacing: Theme.Space.small) {
            Button(action: onToggle) {
                HStack(spacing: Theme.Space.medium) {
                    RoundCheckbox(checked: item.isChecked && appeared, ink: palette.ink)
                    VStack(alignment: .leading, spacing: Theme.Space.tiny) {
                        Text(item.name).font(Theme.Typography.body)
                            .strikethrough(item.isChecked && appeared, color: Theme.successText)
                            .foregroundStyle(item.isChecked ? Theme.successText : Theme.text)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(item.quantityDescription).font(Theme.Typography.detail)
                            .foregroundStyle(item.isChecked ? Theme.successText : Theme.secondaryText)
                    }
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, minHeight: Theme.minimumTapSize)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(item.name), \(item.quantityDescription)")
            .accessibilityValue(item.isChecked ? "Completed" : "To buy")
            .accessibilityHint("Double tap to \(item.isChecked ? "uncheck" : "check off").")
            .accessibilityIdentifier("item-\(ItemParser.normalizedName(item.name))")
            .accessibilityAction(named: "Edit", onEdit)
            .accessibilityAction(named: "Delete", onDelete)

            Button(action: onEdit) {
                Image(systemName: "pencil")
                    .font(Theme.Typography.heading)
                    .foregroundStyle(palette.ink)
                    .frame(minWidth: Theme.minimumTapSize, minHeight: Theme.minimumTapSize)
                    .background(palette.fill, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Edit \(item.name)")
            .accessibilityHint("Change the name, quantity, unit, or category.")
            .accessibilityIdentifier("edit-item-\(ItemParser.normalizedName(item.name))")
        }
        .padding(.vertical, Theme.Space.small)
        .opacity(appeared ? 1 : 0)
        .scaleEffect(appeared || reduceMotion ? 1 : 0.96)
        .offset(x: appeared || reduceMotion ? 0 : imported ? 28 : 0,
                y: appeared || reduceMotion ? 0 : imported ? 24 : 8)
        .onAppear { withAnimation(Theme.animation(reduceMotion: reduceMotion)) { appeared = true } }
        .swipeActions(edge: .trailing) {
            Button("Delete", role: .destructive, action: onDelete)
            Button("Edit", action: onEdit).tint(Theme.primary)
        }
        .contextMenu {
            Button("Edit", systemImage: "pencil", action: onEdit)
            Button("Delete", systemImage: "trash", role: .destructive, action: onDelete)
        }
    }
}
