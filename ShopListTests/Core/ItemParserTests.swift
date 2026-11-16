import XCTest
#if canImport(ShopListCore)
@testable import ShopListCore
#else
@testable import ShopList
#endif

final class ItemParserTests: XCTestCase {
    func testOCRSamples() {
        let samples: [(String, String, Double, String?)] = [
            ("• apples", "apples", 1, nil),
            ("- bread", "bread", 1, nil),
            ("[ ] milk", "milk", 1, nil),
            ("[x] eggs", "eggs", 1, nil),
            ("☐ bananas", "bananas", 1, nil),
            ("✓ rice", "rice", 1, nil),
            ("1. carrots", "carrots", 1, nil),
            ("12) yogurt", "yogurt", 1, nil),
            ("1.milk", "milk", 1, nil),
            ("2)bread", "bread", 1, nil),
            ("2 milk", "milk", 2, nil),
            ("2x cheese", "cheese", 2, nil),
            ("x2 cheese", "cheese", 2, nil),
            ("3× onions", "onions", 3, nil),
            ("bread x2", "bread", 2, nil),
            ("eggs (3)", "eggs", 3, nil),
            ("2 lbs potatoes", "potatoes", 2, "lb"),
            ("1.5 kg beef", "beef", 1.5, "kg"),
            ("1/2 lb salmon", "salmon", 0.5, "lb"),
            ("milk 2 L", "milk", 2, "L"),
            ("tomatoes 2x", "tomatoes", 2, nil),
            ("tomatoes 2×", "tomatoes", 2, nil),
            (" -- [ ] 2x   whole   milk !!! ", "whole milk", 2, nil),
            ("• [X]  3 cans of beans..", "beans", 3, "cans"),
            ("• gluten-free bread", "gluten-free bread", 1, nil),
            ("🛒 oranges ???", "oranges", 1, nil)
        ]
        for (input, name, quantity, unit) in samples {
            let result = ItemParser.parseOCR(input)
            XCTAssertEqual(result.count, 1, input)
            XCTAssertEqual(result.first?.name, name, input)
            XCTAssertEqual(result.first?.quantity, quantity, input)
            XCTAssertEqual(result.first?.unit, unit, input)
        }
    }

    func testCommaAndNewlineEntry() {
        XCTAssertEqual(ItemParser.parseOCR("eggs, bread, bananas\n2 milk\r\n• rice").map(\.name), ["eggs", "bread", "bananas", "milk", "rice"])
    }

    func testDuplicateNamesAcrossOCRAndExistingList() {
        let result = ItemParser.parseOCR("Milk\nmilk x2\nBREAD\nbread\nCafé\ncafe", existingNames: [" MILK "])
        XCTAssertEqual(result.map(\.name), ["BREAD", "Café"])
    }

    func testMessyOCRDiscardsJunkAndHeaders() {
        let text = "SHOPPING LIST\n[ ]\n---\n!!\na\n12345\n• [ ] 2x apples !!!\n☐ bread (3)\n1.  milk\n..."
        XCTAssertEqual(ItemParser.parseOCR(text).map(\.name), ["apples", "bread", "milk"])
    }

    func testTypedQuantities() {
        XCTAssertEqual(ItemParser.parseTyped("2 milk"), [ParsedItem(name: "milk", quantity: 2)])
        XCTAssertEqual(ItemParser.parseTyped("milk x2"), [ParsedItem(name: "milk", quantity: 2)])
        XCTAssertEqual(ItemParser.parseTyped("eggs, bread, bananas").count, 3)
        XCTAssertEqual(ItemParser.parseTyped("2 milk\n3 bread").map(\.quantity), [2, 3])
    }

    func testInvalidAndEmptyInputs() {
        for text in ["", "   ", "•", "[]", "[ ]", "1.", "...", "x", "42", "\n,\n", "0 milk", "milk x0", "1/0 lb beef"] {
            XCTAssertTrue(ItemParser.parseTyped(text).isEmpty, text)
        }
    }

    func testNameNormalizationKeepsWordBoundaries() {
        XCTAssertEqual(ItemParser.normalizedName("  Café--MILK! "), "cafe milk")
    }
}
