import Foundation

enum MockOCR {
    static var text: String {
        guard let url = Bundle.main.url(forResource: "MockOCR", withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return "• 2 milk\n[ ] eggs\n1. bread\nbananas (3)" }
        return text
    }
}
