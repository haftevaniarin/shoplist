import XCTest
import SwiftData
@testable import ShopList

@MainActor
final class AppTests: XCTestCase {
    func testStoredItemsAndCompletedDeletion() throws {
        let container = try Persistence.makeContainer(inMemory: true)
        let context = container.mainContext
        let model = ShoppingListViewModel()
        model.entryText = "2 milk, bread"
        model.addTyped(existing: [], context: context)
        let items = try context.fetch(FetchDescriptor<ShoppingItem>())
        XCTAssertEqual(items.count, 2)
        let milk = try XCTUnwrap(items.first { $0.name == "milk" })
        XCTAssertEqual(milk.quantity, 2)
        XCTAssertEqual(milk.itemCategory, .dairy)
        XCTAssertTrue(model.entryText.isEmpty)
        model.toggle(milk, context: context)
        XCTAssertTrue(milk.isChecked)
        model.delete(items.filter(\.isChecked), context: context)
        XCTAssertEqual(try context.fetch(FetchDescriptor<ShoppingItem>()).map(\.name), ["bread"])
    }

    func testReviewDoesNotInsertAndRechecksEditedDuplicates() throws {
        let container = try Persistence.makeContainer(inMemory: true)
        let model = PhotoImportViewModel()
        model.review(text: "milk\nbread\nbananas", existingNames: ["milk"])
        XCTAssertEqual(model.candidates.count, 2)
        XCTAssertEqual(try container.mainContext.fetchCount(FetchDescriptor<ShoppingItem>()), 0)
        model.candidates[0].text = "2 milk"
        XCTAssertEqual(model.itemsToImport(existingNames: ["milk"]).map(\.name), ["bananas"])
        model.candidates[1].isSelected = false
        XCTAssertTrue(model.itemsToImport(existingNames: ["milk"]).isEmpty)
    }

    func testReviewQuantityRoundTripAndDeduplication() {
        let model = PhotoImportViewModel()
        model.review(text: "2 lb apples\n3 bread\n0.5 kg beef", existingNames: [])
        XCTAssertEqual(model.itemsToImport(existingNames: []).map(\.quantity), [2, 3, 0.5])
        XCTAssertEqual(model.itemsToImport(existingNames: []).map(\.unit), ["lb", nil, "kg"])
        model.candidates[1].text = "APPLES x4"
        XCTAssertEqual(model.itemsToImport(existingNames: []).map(\.name), ["apples", "beef"])
    }

    func testReviewKeepsFractionalAmountsAndAvoidsThousandsSeparators() {
        let model = PhotoImportViewModel()
        model.review(text: "1/3 kg beef\n1000 g rice", existingNames: [])
        XCTAssertEqual(model.itemsToImport(existingNames: []).map(\.quantity), [1.0 / 3.0, 1000])
        XCTAssertEqual(model.itemsToImport(existingNames: []).map(\.name), ["beef", "rice"])
    }
}
