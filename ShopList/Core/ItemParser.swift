import Foundation

public struct ParsedItem: Equatable, Sendable {
    public var name: String
    public var quantity: Double
    public var unit: String?
    public var category: GroceryCategory

    public init(name: String, quantity: Double = 1, unit: String? = nil, category: GroceryCategory? = nil) {
        self.name = name
        self.quantity = quantity
        self.unit = unit
        self.category = category ?? CategoryClassifier.suggest(for: name)
    }
}

public enum ItemParser {
    private static let number = #"(?:\d+\s*/\s*\d+|\d+(?:\.\d+)?(?:[eE][+-]?\d+)?)"#
    private static let units = #"(?:lbs?|pounds?|kg|kilograms?|g|grams?|oz|ounces?|liters?|litres?|l|ml|gallons?|gal|cups?|cans?|bags?|box(?:es)?|bottles?|packs?|bunch(?:es)?|cartons?|dozen)"#

    public static func parseTyped(_ text: String, existingNames: [String] = [], overrides: [String: GroceryCategory] = [:]) -> [ParsedItem] {
        parse(text, existingNames: existingNames, overrides: overrides)
    }

    public static func parseOCR(_ text: String, existingNames: [String] = [], overrides: [String: GroceryCategory] = [:]) -> [ParsedItem] {
        parse(text, existingNames: existingNames, overrides: overrides)
    }

    public static func normalizedName(_ name: String) -> String {
        name.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }.joined(separator: " ")
    }

    private static func parse(_ text: String, existingNames: [String], overrides: [String: GroceryCategory]) -> [ParsedItem] {
        var seen = Set(existingNames.map(normalizedName))
        return text.components(separatedBy: CharacterSet(charactersIn: ",\n\r;"))
            .compactMap { raw in
                guard var item = parseLine(raw) else { return nil }
                let key = normalizedName(item.name)
                guard seen.insert(key).inserted else { return nil }
                item.category = CategoryClassifier.suggest(for: item.name, overrides: overrides)
                return item
            }
    }

    private static func parseLine(_ raw: String) -> ParsedItem? {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        // Strip list decorations repeatedly, including numbered entries and OCR checkboxes.
        let decorations = #"^\s*(?:\[[ xX✓✔]?\]|[☐☑☒□■✓✔•●◦▪*+–—-]|\d+[.)]\s*(?=\D)|\(\d+\)\s+(?=\D))\s*"#
        while let match = capture(decorations, in: text), !match[0].isEmpty {
            text.removeFirst(match[0].count)
        }
        text = text.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
        var quantity: Double = 1
        var unit: String?
        if let match = capture("^(?:[xX×]\\s*)?(" + number + ")\\s*(?:[xX×]\\s*|(" + units + ")\\b\\s*(?:of\\s+)?|\\s+)(.+)$", in: text) {
            guard let value = amount(match[1]), value.isFinite, value > 0 else { return nil }
            quantity = value
            unit = canonicalUnit(match[2])
            text = match[3]
        } else if let match = capture("^(.+?)\\s*(?:[xX×]\\s*(" + number + ")|\\((" + number + ")\\)|\\s+(" + number + ")\\s*([xX×]|" + units + "))\\s*$", in: text) {
            guard let value = amount([match[2], match[3], match[4]].first(where: { !$0.isEmpty }) ?? ""), value.isFinite, value > 0 else { return nil }
            text = match[1]
            quantity = value
            unit = canonicalUnit(match[5])
        }
        // Keep internal punctuation (e.g. gluten-free); remove stray marks at edges.
        text = text.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        let key = normalizedName(text)
        let headers: Set<String> = ["shopping list", "grocery list", "groceries", "list", "done"]
        guard key.count >= 2, key.unicodeScalars.contains(where: CharacterSet.letters.contains), !headers.contains(key) else { return nil }
        return ParsedItem(name: text, quantity: quantity, unit: unit)
    }

    private static func capture(_ pattern: String, in text: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
        return (0..<match.numberOfRanges).map { index in
            guard let range = Range(match.range(at: index), in: text) else { return "" }
            return String(text[range])
        }
    }

    private static func amount(_ value: String) -> Double? {
        let parts = value.components(separatedBy: "/").map { $0.trimmingCharacters(in: .whitespaces) }
        if parts.count == 2, let top = Double(parts[0]), let bottom = Double(parts[1]), bottom != 0 { return top / bottom }
        return Double(value)
    }

    private static func canonicalUnit(_ raw: String) -> String? {
        switch raw.lowercased() {
        case "", "x", "×": return nil
        case "lb", "lbs", "pound", "pounds": return "lb"
        case "kg", "kilogram", "kilograms": return "kg"
        case "g", "gram", "grams": return "g"
        case "oz", "ounce", "ounces": return "oz"
        case "l", "liter", "liters", "litre", "litres": return "L"
        case "gallon", "gallons", "gal": return "gal"
        default: return raw.lowercased()
        }
    }
}
