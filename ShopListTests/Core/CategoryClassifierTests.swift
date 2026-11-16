import XCTest
#if canImport(ShopListCore)
@testable import ShopListCore
#else
@testable import ShopList
#endif

final class CategoryClassifierTests: XCTestCase {
    func testBuiltInCategories() {
        let cases: [(String, GroceryCategory)] = [
            ("bananas", .produce), ("whole milk", .dairy), ("salmon", .meatAndSeafood),
            ("bread", .bakery), ("brown rice", .pantry), ("frozen peas", .frozen),
            ("paper towels", .household), ("mystery item", .other)
        ]
        for (name, expected) in cases { XCTAssertEqual(CategoryClassifier.suggest(for: name), expected, name) }
    }

    func testPhrasesPrecedenceAndWordBoundaries() {
        XCTAssertEqual(CategoryClassifier.suggest(for: "peanut butter"), .pantry)
        XCTAssertEqual(CategoryClassifier.suggest(for: "ice cream"), .frozen)
        XCTAssertEqual(CategoryClassifier.suggest(for: "frozen chicken"), .frozen)
        XCTAssertEqual(CategoryClassifier.suggest(for: "soap"), .household)
        XCTAssertEqual(CategoryClassifier.suggest(for: "pineapple"), .other)
        XCTAssertEqual(CategoryClassifier.suggest(for: "MILK"), .dairy)
    }

    func testOverridesAndParserSuggestions() {
        let overrides: [String: GroceryCategory] = ["oat milk": .pantry]
        XCTAssertEqual(CategoryClassifier.suggest(for: "Oat milk", overrides: overrides), .pantry)
        XCTAssertEqual(ItemParser.parseTyped("2 oat milk", overrides: overrides).first?.category, .pantry)
        XCTAssertEqual(ItemParser.parseTyped("bananas").first?.category, .produce)
    }
}
