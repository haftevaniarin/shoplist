import SwiftUI
import SwiftData

@main
struct ShopListApp: App {
    @State private var container: ModelContainer?
    @State private var startupError: String?

    var body: some Scene {
        WindowGroup {
            Group {
                if let container {
                    ShoppingListView().modelContainer(container)
                } else if let startupError {
                    ContentUnavailableView {
                        Label("Couldn’t Open Your List", systemImage: "externaldrive.badge.exclamationmark")
                    } description: {
                        Text(startupError)
                    } actions: {
                        Button("Retry", action: openStore)
                    }
                } else {
                    VStack(spacing: Theme.Space.regular) {
                        ShopListLogo().frame(width: 100, height: 100)
                        ProgressView("Getting your basket ready…")
                    }.frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .task { if container == nil { openStore() } }
            .shopListStyle()
        }
    }

    private func openStore() {
        do {
            #if DEBUG
            let inMemory = ProcessInfo.processInfo.arguments.contains("--ui-testing")
            #else
            let inMemory = false
            #endif
            container = try Persistence.makeContainer(inMemory: inMemory)
            startupError = nil
        } catch {
            startupError = "Your saved list couldn’t be loaded. Please try again. Your data has not been erased."
        }
    }
}
