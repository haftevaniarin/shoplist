import Foundation
import SwiftData

@MainActor enum ListHistoryService {
    /// Insertion of the snapshot and removal of live items are committed together.
    /// Callers roll back the context and present an error if this save fails.
    static func archive(_ items: [ShoppingItem], context: ModelContext, completedAt: Date = Date()) throws -> ArchivedShoppingList? {
        guard !items.isEmpty else { return nil }
        let archive = try ArchivedShoppingList(items: items, completedAt: completedAt)
        context.insert(archive)
        items.forEach { context.delete($0) }
        try context.save()
        return archive
    }

    /// Undo is available only while the next list is still empty.
    static func undo(_ archive: ArchivedShoppingList, unchecking itemID: UUID?, context: ModelContext) throws -> Bool {
        guard try context.fetchCount(FetchDescriptor<ShoppingItem>()) == 0 else { return false }
        for snapshot in try archive.contents() {
            let item = ShoppingItem(name: snapshot.name, quantity: snapshot.quantity, unit: snapshot.unit, category: snapshot.itemCategory)
            item.id = snapshot.id
            item.category = snapshot.category
            item.createdAt = snapshot.createdAt
            item.isChecked = snapshot.id == itemID ? false : snapshot.isChecked
            context.insert(item)
        }
        context.delete(archive)
        try context.save()
        return true
    }
}
