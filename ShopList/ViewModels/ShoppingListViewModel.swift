import SwiftUI
import SwiftData
import Observation

@Observable @MainActor
final class ShoppingListViewModel {
    var entryText = ""
    var doneExpanded = true
    var errorMessage: String?
    var notice: String?
    var automaticallyArchivesCompletedLists = true
    private(set) var lastArchivedList: ArchivedShoppingList?
    private var lastCompletedItemID: UUID?

    func addTyped(existing: [ShoppingItem], context: ModelContext) {
        let parsed = ItemParser.parseTyped(entryText, existingNames: existing.map(\.name))
        guard !parsed.isEmpty else {
            notice = "Enter an item with at least two letters, or an item that isn’t already on your list."
            return
        }
        if insert(parsed, context: context) {
            entryText = ""
            notice = nil
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }

    @discardableResult
    func insert(_ items: [ParsedItem], context: ModelContext) -> Bool {
        for item in items {
            context.insert(ShoppingItem(name: item.name, quantity: item.quantity, unit: item.unit, category: item.category))
        }
        let saved = save(context)
        if saved { lastArchivedList = nil }
        return saved
    }

    @discardableResult
    func toggle(_ item: ShoppingItem, context: ModelContext) -> ArchivedShoppingList? {
        let itemID = item.id
        item.isChecked.toggle()
        if automaticallyArchivesCompletedLists && item.isChecked {
            do {
                let current = try context.fetch(FetchDescriptor<ShoppingItem>())
                if !current.isEmpty && current.allSatisfy(\.isChecked) {
                    let archive = try ListHistoryService.archive(current, context: context)
                    lastArchivedList = archive
                    lastCompletedItemID = itemID
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    return archive
                }
            } catch {
                context.rollback()
                errorMessage = "Your list couldn’t be saved to History. Please try again; your items are still here."
                return nil
            }
        }
        if save(context) { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
        return nil
    }

    @discardableResult
    func finishList(_ items: [ShoppingItem], context: ModelContext) -> Bool {
        do {
            guard let archive = try ListHistoryService.archive(items, context: context) else { return false }
            lastArchivedList = archive
            lastCompletedItemID = nil
            notice = nil
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            return true
        } catch {
            context.rollback()
            errorMessage = "Your list couldn’t be saved to History. Please try again; your items are still here."
            return false
        }
    }

    @discardableResult
    func undoArchive(context: ModelContext) -> Bool {
        guard let archive = lastArchivedList else { return false }
        do {
            guard try ListHistoryService.undo(archive, unchecking: lastCompletedItemID, context: context) else { return false }
            lastArchivedList = nil
            lastCompletedItemID = nil
            return true
        } catch {
            context.rollback()
            errorMessage = "Your list couldn’t be restored. It’s still saved in History. Please try again."
            return false
        }
    }

    func delete(_ items: [ShoppingItem], context: ModelContext) {
        items.forEach { context.delete($0) }
        _ = save(context)
    }

    @discardableResult
    func save(_ context: ModelContext) -> Bool {
        do {
            try context.save()
            return true
        } catch {
            context.rollback()
            errorMessage = "Your changes couldn’t be saved. Please try again."
            return false
        }
    }
}
