import SwiftUI

struct PillButtonStyle: ButtonStyle {
    enum Kind { case primary, accent, soft }
    var kind: Kind = .accent
    var compact = false
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var fill: Color {
        switch kind {
        case .primary: Theme.primary
        case .accent: Theme.accent
        case .soft: Theme.category(.produce).fill
        }
    }
    private var ink: Color {
        switch kind {
        case .primary: Theme.onPrimary
        case .accent: Theme.onAccent
        case .soft: Theme.category(.produce).ink
        }
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.Typography.button)
            .padding(.horizontal, compact ? Theme.Space.medium : Theme.Space.large)
            .padding(.vertical, Theme.Space.small)
            .frame(minHeight: Theme.minimumTapSize)
            .foregroundStyle(isEnabled ? ink : Theme.secondaryText)
            .background(isEnabled ? fill : Theme.category(.other).fill, in: RoundedRectangle(cornerRadius: Theme.Radius.pill))
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(Theme.animation(reduceMotion: reduceMotion), value: configuration.isPressed)
    }
}

struct PillButton: View {
    let title: String
    let symbol: String
    var kind: PillButtonStyle.Kind = .soft
    var compact = false
    var iconOnly = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            if iconOnly {
                Image(systemName: symbol)
            } else {
                Label(title, systemImage: symbol).labelStyle(.titleAndIcon)
            }
        }
        .buttonStyle(PillButtonStyle(kind: kind, compact: compact))
        .accessibilityLabel(title)
    }
}

struct MarketCircleButton: View {
    let symbol: String
    let label: String
    var kind: PillButtonStyle.Kind = .accent
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(Theme.Typography.heading)
                .frame(minWidth: 32, minHeight: 32)
        }
        .buttonStyle(PillButtonStyle(kind: kind, compact: true))
        .clipShape(Circle())
        .accessibilityLabel(label)
    }
}
