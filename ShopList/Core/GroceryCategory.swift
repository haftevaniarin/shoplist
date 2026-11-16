import Foundation

public enum GroceryCategory: String, CaseIterable, Codable, Identifiable, Sendable {
    case produce = "Produce"
    case dairy = "Dairy"
    case meatAndSeafood = "Meat & Seafood"
    case bakery = "Bakery"
    case pantry = "Pantry"
    case frozen = "Frozen"
    case household = "Household"
    case other = "Other"

    public var id: String { rawValue }
    public var symbol: String {
        switch self {
        case .produce: "carrot"
        case .dairy: "cup.and.saucer"
        case .meatAndSeafood: "fish"
        case .bakery: "birthday.cake"
        case .pantry: "cabinet"
        case .frozen: "snowflake"
        case .household: "house"
        case .other: "basket"
        }
    }
}
