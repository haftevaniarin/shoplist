import Foundation
import SwiftData

/// An immutable snapshot, separate from the live ShoppingItem store.
/// Keeping the original item schema intact also preserves existing on-device lists.
@Model
final class ArchivedShoppingList {
    var id: UUID = UUID()
    var title: String = "Shopping list"
    var startedAt: Date = Date()
    var completedAt: Date = Date()
    var itemCount: Int = 0
    var itemsData: Data = Data()

    init(items: [ShoppingItem], completedAt: Date = Date()) throws {
        let snapshots = items.sorted { $0.createdAt < $1.createdAt }.map(ArchivedShoppingItem.init)
        self.startedAt = items.map(\.createdAt).min() ?? completedAt
        self.completedAt = completedAt
        self.itemCount = snapshots.count
        self.itemsData = try JSONEncoder().encode(snapshots)
    }

    func contents() throws -> [ArchivedShoppingItem] {
        try JSONDecoder().decode([ArchivedShoppingItem].self, from: itemsData)
    }
}

struct ArchivedShoppingItem: Codable, Identifiable, Equatable {
    let id: UUID
    let name: String
    let quantity: Double
    let unit: String?
    let category: String
    let isChecked: Bool
    let createdAt: Date

    init(_ item: ShoppingItem) {
        id = item.id
        name = item.name
        quantity = item.quantity
        unit = item.unit
        category = item.category
        isChecked = item.isChecked
        createdAt = item.createdAt
    }

    var itemCategory: GroceryCategory { GroceryCategory(rawValue: category) ?? .other }
    var quantityDescription: String {
        let value = quantity.formatted(.number.precision(.fractionLength(0...3)))
        return unit.map { "\(value) \($0)" } ?? "\(value) ×"
    }
}
