import SwiftUI

/// The header of a native List section, keeping swipe actions on its item rows.
struct CategoryCard: View {
    let category: GroceryCategory
    let count: Int
    private var palette: Theme.CategoryPalette { Theme.category(category) }

    var body: some View {
        HStack(spacing: Theme.Space.medium) {
            Image(systemName: palette.symbol)
                .font(Theme.Typography.heading)
                .frame(width: 32, height: 32)
                .background(palette.ink.opacity(0.08), in: RoundedRectangle(cornerRadius: Theme.Radius.field))
                .accessibilityHidden(true)
            Text(category.rawValue).font(Theme.Typography.heading).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: Theme.Space.small)
            CountBadge(count: count, fill: palette.ink.opacity(0.08), ink: palette.ink)
        }
        .foregroundStyle(palette.ink)
        .padding(.horizontal, Theme.Space.regular)
        .padding(.vertical, Theme.Space.small)
        .background(palette.fill, in: UnevenRoundedRectangle(topLeadingRadius: Theme.Radius.card, topTrailingRadius: Theme.Radius.card))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(category.rawValue), \(count) \(count == 1 ? "item" : "items")")
        .accessibilityAddTraits(.isHeader)
    }
}

struct CountBadge: View {
    let count: Int
    var fill: Color = Theme.success
    var ink: Color = Theme.successText

    var body: some View {
        Text(count.formatted()).font(Theme.Typography.caption)
            .padding(.horizontal, Theme.Space.medium).padding(.vertical, Theme.Space.small)
            .foregroundStyle(ink).background(fill, in: Capsule())
            .accessibilityLabel("\(count) items")
    }
}
