import Foundation

/// Pure classification. Callers may supply local overrides; no persistence or UI here.
public enum CategoryClassifier {
    public static let keywords: [GroceryCategory: [String]] = [
        .produce: ["apple", "apples", "banana", "bananas", "orange", "oranges", "lemon", "lime", "avocado", "tomato", "tomatoes", "onion", "onions", "potato", "potatoes", "carrot", "carrots", "lettuce", "spinach", "broccoli", "berries", "strawberries", "grapes", "cucumber", "garlic", "mushrooms"],
        .dairy: ["milk", "eggs", "egg", "cheese", "yogurt", "yoghurt", "butter", "cream"],
        .meatAndSeafood: ["chicken", "beef", "pork", "turkey", "salmon", "fish", "shrimp", "bacon", "steak", "sausage", "tuna"],
        .bakery: ["bread", "bagel", "bagels", "buns", "rolls", "croissant", "tortillas", "muffins"],
        .pantry: ["rice", "pasta", "flour", "sugar", "salt", "pepper", "oil", "beans", "lentils", "cereal", "oats", "coffee", "tea", "honey", "sauce", "spices", "peanut butter"],
        .frozen: ["frozen", "ice cream", "ice", "popsicles"],
        .household: ["soap", "detergent", "shampoo", "toothpaste", "tissues", "paper towels", "toilet paper", "trash bags", "dishwasher", "cleaner"]
    ]

    public static func suggest(for name: String, overrides: [String: GroceryCategory] = [:]) -> GroceryCategory {
        let normalized = ItemParser.normalizedName(name)
        if let exact = overrides[normalized] { return exact }
        let padded = " " + normalized + " "
        // Longest phrase wins. Frozen takes precedence over the underlying food category.
        let order: [GroceryCategory] = [.frozen, .household, .pantry, .produce, .dairy, .meatAndSeafood, .bakery]
        var best: (category: GroceryCategory, length: Int)?
        for category in order {
            for keyword in keywords[category, default: []] {
                let key = ItemParser.normalizedName(keyword)
                if padded.contains(" " + key + " "), best == nil || key.count > best!.length {
                    best = (category, key.count)
                }
            }
        }
        if padded.contains(" frozen ") { return .frozen }
        return best?.category ?? .other
    }
}
