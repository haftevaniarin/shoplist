import Foundation

struct ReviewCandidate: Identifiable {
    let id = UUID()
    var text: String
    var isSelected = true

    init(item: ParsedItem) {
        // Round-trip the exact amount using locale-independent text, without comma grouping.
        var quantity = String(item.quantity)
        if quantity.hasSuffix(".0") { quantity.removeLast(2) }
        if let unit = item.unit { text = "\(quantity) \(unit) \(item.name)" }
        else if item.quantity != 1 { text = "\(item.name) x\(quantity)" }
        else { text = item.name }
    }
}
