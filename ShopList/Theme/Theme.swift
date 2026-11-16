import SwiftUI
import UIKit

/// Semantic tokens. All color values live in Assets.xcassets with light/dark variants.
enum Theme {
    static let primary = Color("ThemePrimary")
    static let onPrimary = Color("ThemeOnPrimary")
    static let accent = Color("ThemeAccent")
    static let onAccent = Color("ThemeOnAccent")
    static let background = Color("ThemeBackground")
    static let surface = Color("ThemeSurface")
    static let text = Color("ThemeText")
    static let secondaryText = Color("ThemeSecondaryText")
    static let border = Color("ThemeBorder")
    static let success = Color("ThemeSuccess")
    static let successText = Color("ThemeSuccessText")
    static let error = Color("ThemeError")

    enum Typography {
        static let title = Font.system(.largeTitle, design: .rounded, weight: .bold)
        static let navigation = Font.system(.title2, design: .rounded, weight: .bold)
        static let heading = Font.system(.headline, design: .rounded, weight: .bold)
        static let body = Font.system(.body, design: .rounded)
        static let detail = Font.system(.subheadline, design: .rounded)
        static let caption = Font.system(.caption, design: .rounded, weight: .medium)
        static let button = Font.system(.headline, design: .rounded, weight: .semibold)

        static var entry: UIFont {
            let font = UIFont.preferredFont(forTextStyle: .body)
            return UIFont(descriptor: font.fontDescriptor.withDesign(.rounded) ?? font.fontDescriptor, size: 0)
        }
    }

    enum Space {
        static let tiny: CGFloat = 4
        static let small: CGFloat = 8
        static let medium: CGFloat = 12
        static let regular: CGFloat = 16
        static let large: CGFloat = 24
        static let generous: CGFloat = 32
    }

    enum Radius {
        static let field: CGFloat = 18
        static let card: CGFloat = 24
        static let pill: CGFloat = 28
    }

    static let minimumTapSize: CGFloat = 44
    static let shadowRadius: CGFloat = 8
    static let shadowOpacity = 0.06
    static let greetings = ["Let’s go shopping!", "Snack time soon?", "Fresh start!"]

    static func animation(reduceMotion: Bool) -> Animation {
        reduceMotion ? .easeOut(duration: 0.16) : .spring(response: 0.28, dampingFraction: 0.86)
    }

    struct CategoryPalette {
        let fill: Color
        let ink: Color
        let symbol: String
    }

    static func category(_ category: GroceryCategory) -> CategoryPalette {
        let name: String
        let symbol: String
        switch category {
        case .produce: (name, symbol) = ("Produce", "carrot.fill")
        case .dairy: (name, symbol) = ("Dairy", "cup.and.saucer.fill")
        case .meatAndSeafood: (name, symbol) = ("Meat", "fish.fill")
        case .bakery: (name, symbol) = ("Bakery", "birthday.cake.fill")
        case .pantry: (name, symbol) = ("Pantry", "cabinet.fill")
        case .frozen: (name, symbol) = ("Frozen", "snowflake")
        case .household: (name, symbol) = ("Household", "bubbles.and.sparkles")
        case .other: (name, symbol) = ("Other", "basket.fill")
        }
        return CategoryPalette(fill: Color("Category\(name)"), ink: Color("Category\(name)Ink"), symbol: symbol)
    }
}

struct ShopListStyle: ViewModifier {
    func body(content: Content) -> some View {
        content.fontDesign(.rounded)
            .foregroundStyle(Theme.text)
            .tint(Theme.primary)
            .background(Theme.background.ignoresSafeArea())
    }
}

extension View {
    func shopListStyle() -> some View { modifier(ShopListStyle()) }
}
