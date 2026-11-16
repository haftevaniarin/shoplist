import SwiftUI
import SwiftData

#if DEBUG
@MainActor private struct ScreenPreview: View {
    enum Screen { case home, empty, photo, review, processing, edit, launch, history, archived }
    let screen: Screen
    let container: ModelContainer
    let item: ShoppingItem
    let importModel: PhotoImportViewModel
    let archive: ArchivedShoppingList

    init(_ screen: Screen) {
        self.screen = screen
        container = try! Persistence.makeContainer(inMemory: true)
        let samples: [(String, GroceryCategory)] = [
            ("Avocados", .produce), ("Oat milk", .dairy), ("Salmon", .meatAndSeafood),
            ("Sourdough bread", .bakery), ("Brown rice", .pantry), ("Frozen peas", .frozen),
            ("Dish soap", .household), ("Flowers", .other)
        ]
        item = ShoppingItem(name: "Avocados", quantity: 3, category: .produce)
        if screen != .empty {
            container.mainContext.insert(item)
            for (name, category) in samples.dropFirst() {
                container.mainContext.insert(ShoppingItem(name: name, category: category))
            }
            let done = ShoppingItem(name: "Bananas", quantity: 4, category: .produce)
            done.isChecked = true
            container.mainContext.insert(done)
            try! container.mainContext.save()
        }
        importModel = PhotoImportViewModel()
        if screen == .review { importModel.review(text: "2 milk\n3 avocados\nbread\n2 lb potatoes", existingNames: []) }
        if screen == .processing { importModel.isProcessing = true }
        let milk = ShoppingItem(name: "Milk", quantity: 2, unit: "L", category: .dairy)
        milk.createdAt = Date().addingTimeInterval(-90_000)
        milk.isChecked = true
        let apples = ShoppingItem(name: "Apples", quantity: 6, category: .produce)
        apples.createdAt = milk.createdAt.addingTimeInterval(60)
        apples.isChecked = true
        archive = try! ArchivedShoppingList(items: [milk, apples], completedAt: Date().addingTimeInterval(-86_400))
        if screen == .history || screen == .archived {
            container.mainContext.insert(archive)
            try! container.mainContext.save()
        }
    }

    var body: some View {
        Group {
            switch screen {
            case .home, .empty:
                ShoppingListView(focusOnAppear: false)
            case .photo, .processing:
                PhotoImportView(listModel: ShoppingListViewModel(), previewModel: importModel, showChoicesInitially: false)
            case .review:
                NavigationStack {
                    ImportReviewView(model: importModel, existingNames: []) {}
                        .navigationTitle("Review Items").navigationBarTitleDisplayMode(.inline)
                }
            case .edit:
                EditItemView(item: item, model: ShoppingListViewModel())
            case .launch:
                Theme.background.ignoresSafeArea().overlay { ShopListLogo().frame(width: 120, height: 120) }
            case .history:
                ListHistoryView()
            case .archived:
                NavigationStack { ArchivedListDetailView(list: archive) }
            }
        }.modelContainer(container).shopListStyle()
    }
}

#Preview("Home · Light") { ScreenPreview(.home).preferredColorScheme(.light) }
#Preview("Home · Dark") { ScreenPreview(.home).preferredColorScheme(.dark) }
#Preview("Home · Accessibility 5") { ScreenPreview(.home).dynamicTypeSize(.accessibility5) }
#Preview("Empty · Light") { ScreenPreview(.empty).preferredColorScheme(.light) }
#Preview("Empty · Dark") { ScreenPreview(.empty).preferredColorScheme(.dark) }
#Preview("Empty · Accessibility 5") { ScreenPreview(.empty).dynamicTypeSize(.accessibility5) }
#Preview("Photo · Light") { ScreenPreview(.photo).preferredColorScheme(.light) }
#Preview("Photo · Dark") { ScreenPreview(.photo).preferredColorScheme(.dark) }
#Preview("Photo · Accessibility 5") { ScreenPreview(.photo).dynamicTypeSize(.accessibility5) }
#Preview("Review · Light") { ScreenPreview(.review).preferredColorScheme(.light) }
#Preview("Review · Dark") { ScreenPreview(.review).preferredColorScheme(.dark) }
#Preview("Review · Accessibility 5") { ScreenPreview(.review).dynamicTypeSize(.accessibility5) }
#Preview("Reading · Light") { ScreenPreview(.processing).preferredColorScheme(.light) }
#Preview("Reading · Dark") { ScreenPreview(.processing).preferredColorScheme(.dark) }
#Preview("Reading · Accessibility 5") { ScreenPreview(.processing).dynamicTypeSize(.accessibility5) }
#Preview("Edit · Light") { ScreenPreview(.edit).preferredColorScheme(.light) }
#Preview("Edit · Dark") { ScreenPreview(.edit).preferredColorScheme(.dark) }
#Preview("Edit · Accessibility 5") { ScreenPreview(.edit).dynamicTypeSize(.accessibility5) }
#Preview("Launch · Light") { ScreenPreview(.launch).preferredColorScheme(.light) }
#Preview("Launch · Dark") { ScreenPreview(.launch).preferredColorScheme(.dark) }
#Preview("Launch · Accessibility 5") { ScreenPreview(.launch).dynamicTypeSize(.accessibility5) }
#Preview("History · Light") { ScreenPreview(.history).preferredColorScheme(.light) }
#Preview("History · Dark") { ScreenPreview(.history).preferredColorScheme(.dark) }
#Preview("History · Accessibility 5") { ScreenPreview(.history).dynamicTypeSize(.accessibility5) }
#Preview("Past Shop · Light") { ScreenPreview(.archived).preferredColorScheme(.light) }
#Preview("Past Shop · Dark") { ScreenPreview(.archived).preferredColorScheme(.dark) }
#Preview("Past Shop · Accessibility 5") { ScreenPreview(.archived).dynamicTypeSize(.accessibility5) }
#endif
