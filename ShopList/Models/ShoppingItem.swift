import Foundation
import SwiftData

@Model
final class ShoppingItem {
    // Defaults and the absence of unique constraints permit a future CloudKit store.
    var id: UUID = UUID()
    var name: String = ""
    var quantity: Double = 1
    var unit: String?
    var category: String = GroceryCategory.other.rawValue
    var isChecked: Bool = false
    var createdAt: Date = Date()

    init(name: String, quantity: Double = 1, unit: String? = nil, category: GroceryCategory = .other) {
        self.name = name
        self.quantity = quantity
        self.unit = unit
        self.category = category.rawValue
    }

    var itemCategory: GroceryCategory { GroceryCategory(rawValue: category) ?? .other }
    var quantityDescription: String {
        let value = quantity.formatted(.number.precision(.fractionLength(0...3)))
        return unit.map { "\(value) \($0)" } ?? "\(value) ×"
    }
}
