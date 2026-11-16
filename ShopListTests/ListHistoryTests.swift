import XCTest
import SwiftData
@testable import ShopList

@MainActor
final class ListHistoryTests: XCTestCase {
    func testLastCheckedItemArchivesTheWholeListAndStartsEmpty() throws {
        let container = try Persistence.makeContainer(inMemory: true)
        let context = container.mainContext
        let model = ShoppingListViewModel()
        XCTAssertTrue(model.insert([ParsedItem(name: "milk", quantity: 2), ParsedItem(name: "rice", quantity: 0.5, unit: "kg")], context: context))
        let items = try context.fetch(FetchDescriptor<ShoppingItem>(sortBy: [SortDescriptor(\.name)]))
        let earliest = Date(timeIntervalSince1970: 1_700_000_000)
        items[0].createdAt = earliest
        let originalID = items[0].id
        XCTAssertNil(model.toggle(items[0], context: context))
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<ArchivedShoppingList>()), 0)
        let archive = try XCTUnwrap(model.toggle(items[1], context: context))
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<ShoppingItem>()), 0)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<ArchivedShoppingList>()), 1)
        XCTAssertEqual(archive.startedAt, earliest)
        let snapshots = try archive.contents()
        XCTAssertEqual(snapshots.map(\.name), ["milk", "rice"])
        XCTAssertEqual(snapshots[0].id, originalID)
        XCTAssertEqual(snapshots.map(\.quantity), [2, 0.5])
        XCTAssertEqual(snapshots.map(\.unit), [nil, "kg"])
        XCTAssertTrue(snapshots.allSatisfy(\.isChecked))
        XCTAssertEqual(snapshots[1].category, GroceryCategory.pantry.rawValue)
    }

    func testUndoRestoresItemsAndUnchecksTheLastCompletion() throws {
        let container = try Persistence.makeContainer(inMemory: true)
        let context = container.mainContext
        let model = ShoppingListViewModel()
        _ = model.insert([ParsedItem(name: "milk", quantity: 2)], context: context)
        let item = try XCTUnwrap(context.fetch(FetchDescriptor<ShoppingItem>()).first)
        let originalID = item.id
        _ = try XCTUnwrap(model.toggle(item, context: context))
        XCTAssertTrue(model.undoArchive(context: context))
        let restored = try XCTUnwrap(context.fetch(FetchDescriptor<ShoppingItem>()).first)
        XCTAssertEqual(restored.id, originalID)
        XCTAssertEqual(restored.name, "milk")
        XCTAssertEqual(restored.quantity, 2)
        XCTAssertFalse(restored.isChecked)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<ArchivedShoppingList>()), 0)
    }

    func testNewShopCanReuseNamesWithoutChangingTheArchive() throws {
        let container = try Persistence.makeContainer(inMemory: true)
        let context = container.mainContext
        let model = ShoppingListViewModel()
        model.entryText = "2 milk"
        model.addTyped(existing: [], context: context)
        let oldItem = try XCTUnwrap(context.fetch(FetchDescriptor<ShoppingItem>()).first)
        let archive = try XCTUnwrap(model.toggle(oldItem, context: context))
        model.entryText = "3 milk"
        model.addTyped(existing: [], context: context)
        let newItem = try XCTUnwrap(context.fetch(FetchDescriptor<ShoppingItem>()).first)
        XCTAssertEqual(newItem.quantity, 3)
        newItem.name = "oat milk"
        try context.save()
        XCTAssertEqual(try archive.contents().first?.name, "milk")
        XCTAssertEqual(try archive.contents().first?.quantity, 2)
        XCTAssertFalse(model.undoArchive(context: context))
        XCTAssertFalse(try ListHistoryService.undo(archive, unchecking: nil, context: context))
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<ArchivedShoppingList>()), 1)
    }

    func testManualFinishKeepsUncheckedItemsAndDoesNotArchiveEmptyLists() throws {
        let container = try Persistence.makeContainer(inMemory: true)
        let context = container.mainContext
        let model = ShoppingListViewModel()
        XCTAssertFalse(model.finishList([], context: context))
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<ArchivedShoppingList>()), 0)
        _ = model.insert([ParsedItem(name: "bread"), ParsedItem(name: "eggs")], context: context)
        let items = try context.fetch(FetchDescriptor<ShoppingItem>())
        items[0].isChecked = true
        XCTAssertTrue(model.finishList(items, context: context))
        let archive = try XCTUnwrap(context.fetch(FetchDescriptor<ArchivedShoppingList>()).first)
        XCTAssertEqual(archive.itemCount, 2)
        XCTAssertEqual(try archive.contents().filter(\.isChecked).count, 1)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<ShoppingItem>()), 0)
        XCTAssertTrue(model.undoArchive(context: context))
        XCTAssertEqual(try context.fetch(FetchDescriptor<ShoppingItem>()).filter(\.isChecked).count, 1)
    }

    func testSeparateTripsOnTheSameDayStaySeparate() throws {
        let container = try Persistence.makeContainer(inMemory: true)
        let context = container.mainContext
        let date = Date()
        for name in ["milk", "bread"] {
            let item = ShoppingItem(name: name)
            context.insert(item)
            item.isChecked = true
            _ = try ListHistoryService.archive([item], context: context, completedAt: date)
        }
        let archives = try context.fetch(FetchDescriptor<ArchivedShoppingList>())
        XCTAssertEqual(archives.count, 2)
        XCTAssertEqual(Set(archives.map(\.id)).count, 2)
        XCTAssertEqual(try Set(archives.flatMap { try $0.contents().map(\.name) }), Set(["milk", "bread"]))
    }

    func testMigrationPreservesTheExistingItemStoreAndHistorySurvivesReopen() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("list.store")
        let id: UUID = try autoreleasepool {
            // The exact pre-history schema: ShoppingItem remains unchanged.
            let schema = Schema([ShoppingItem.self])
            let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
            let legacy = try ModelContainer(for: schema, configurations: [configuration])
            let item = ShoppingItem(name: "milk", quantity: 2, unit: "L", category: .dairy)
            legacy.mainContext.insert(item)
            try legacy.mainContext.save()
            return item.id
        }
        let archiveID: UUID = try autoreleasepool {
            let upgraded = try Persistence.makeContainer(storeURL: url)
            let items = try upgraded.mainContext.fetch(FetchDescriptor<ShoppingItem>())
            XCTAssertEqual(items.count, 1)
            XCTAssertEqual(items.first?.id, id)
            XCTAssertEqual(items.first?.quantity, 2)
            XCTAssertEqual(items.first?.unit, "L")
            let archive = try XCTUnwrap(ListHistoryService.archive(items, context: upgraded.mainContext))
            return archive.id
        }
        let reopened = try Persistence.makeContainer(storeURL: url)
        XCTAssertEqual(try reopened.mainContext.fetchCount(FetchDescriptor<ShoppingItem>()), 0)
        let archive = try XCTUnwrap(reopened.mainContext.fetch(FetchDescriptor<ArchivedShoppingList>()).first)
        XCTAssertEqual(archive.id, archiveID)
        let snapshot = try XCTUnwrap(archive.contents().first)
        XCTAssertEqual(snapshot.id, id)
        XCTAssertEqual(snapshot.name, "milk")
        XCTAssertEqual(snapshot.quantity, 2)
        XCTAssertEqual(snapshot.unit, "L")
        XCTAssertEqual(snapshot.category, GroceryCategory.dairy.rawValue)
    }
}
