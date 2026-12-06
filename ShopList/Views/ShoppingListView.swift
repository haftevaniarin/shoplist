import SwiftUI
import SwiftData
import UIKit

struct ShoppingListView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @Query(sort: \ShoppingItem.createdAt) private var items: [ShoppingItem]
    @State private var model = ShoppingListViewModel()
    @State private var focused = false
    @State private var editingItem: ShoppingItem?
    @State private var showingImport = false
    @State private var showingHistory = false
    @State private var confirmingFinish = false
    @State private var greeting = Theme.greetings.randomElement() ?? "Let’s go shopping!"
    @State private var burst = 0
    @State private var toast: String?
    @State private var toastGeneration = UUID()
    @State private var importArrivals = false
    var focusOnAppear = true

    private var completed: [ShoppingItem] { items.filter(\.isChecked) }
    private var allDone: Bool { !items.isEmpty && items.allSatisfy(\.isChecked) }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: Theme.Space.tiny) {
                        Text("Jot & Shop").font(Theme.Typography.title).accessibilityAddTraits(.isHeader)
                        Text(greeting).font(Theme.Typography.detail)
                        if let started = items.map(\.createdAt).min() {
                            Text("Started \(started.formatted(date: .abbreviated, time: .omitted))")
                                .font(Theme.Typography.caption).foregroundStyle(Theme.secondaryText)
                        }
                    }.foregroundStyle(Theme.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, Theme.Space.small)
                        .listRowBackground(Color.clear).listRowSeparator(.hidden)
                }
                if items.isEmpty {
                    if model.lastArchivedList != nil {
                        Section {
                            VStack(spacing: Theme.Space.medium) {
                                Label("Your last shop is saved in History.", systemImage: "archivebox.fill")
                                    .font(Theme.Typography.detail).foregroundStyle(Theme.secondaryText)
                                PillButton(title: "Undo finish", symbol: "arrow.uturn.backward") {
                                    if model.undoArchive(context: context) {
                                        toast = nil
                                        focused = true
                                    }
                                }.accessibilityIdentifier("undoArchiveButton")
                            }.frame(maxWidth: .infinity).padding(.vertical, Theme.Space.small)
                        }.listRowBackground(Color.clear)
                    }
                    EmptyBasketView().listRowBackground(Color.clear).listRowSeparator(.hidden)
                }
                ForEach(GroceryCategory.allCases) { category in
                    let categoryItems = items.filter { !$0.isChecked && $0.itemCategory == category }
                    if !categoryItems.isEmpty {
                        Section {
                            CategoryCard(category: category, count: categoryItems.count)
                                .listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
                            ForEach(categoryItems) { item in row(item, isLast: item.id == categoryItems.last?.id) }
                        }.listRowSeparator(.hidden)
                    }
                }
                if !completed.isEmpty {
                    Section {
                        DisclosureGroup(isExpanded: $model.doneExpanded) {
                            ForEach(completed) { item in row(item) }
                        } label: {
                            Label("Done (\(completed.count))", systemImage: "sun.max.fill")
                                .font(Theme.Typography.heading).foregroundStyle(Theme.successText)
                                .padding(.vertical, Theme.Space.small)
                        }.listRowBackground(Theme.success)
                    }.listRowSeparator(.hidden)
                }
            }
            .listStyle(.insetGrouped).listSectionSpacing(Theme.Space.regular)
            .scrollContentBackground(.hidden).background(Theme.background)
            .scrollDismissesKeyboard(.interactively)
            .animation(reduceMotion ? nil : Theme.animation(reduceMotion: false), value: items.map { "\($0.id)-\($0.isChecked)" })
            .navigationTitle("").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    PillButton(title: "History", symbol: "clock.arrow.circlepath", compact: true, iconOnly: typeSize.isAccessibilitySize) {
                        focused = false
                        showingHistory = true
                    }.accessibilityIdentifier("historyButton")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("Finish list", systemImage: "archivebox.fill") { confirmingFinish = true }
                            .disabled(items.isEmpty).accessibilityIdentifier("finishListButton")
                        Button("Clear completed", systemImage: "sparkles") {
                            withAnimation(reduceMotion ? nil : Theme.animation(reduceMotion: false)) { model.delete(completed, context: context) }
                        }.disabled(completed.isEmpty).accessibilityLabel("Clear completed items")
                    } label: {
                        Image(systemName: "ellipsis").font(Theme.Typography.heading)
                            .frame(minWidth: Theme.minimumTapSize, minHeight: Theme.minimumTapSize)
                            .background(Theme.category(.produce).fill, in: Circle())
                    }.accessibilityLabel("List actions").accessibilityIdentifier("listActionsButton")
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) { addBar }
            .overlay(alignment: .top) {
                ZStack(alignment: .top) {
                    if let toast {
                        MarketToast(message: toast, symbol: "sparkles")
                            .padding(.horizontal, Theme.Space.regular).padding(.top, Theme.Space.small)
                            .transition(.opacity)
                    }
                    ConfettiView(trigger: burst)
                }.allowsHitTesting(false)
            }
            .sheet(item: $editingItem, onDismiss: { focused = true }) { item in
                EditItemView(item: item, model: model)
            }
            .sheet(isPresented: $showingImport, onDismiss: { focused = true }) {
                PhotoImportView(listModel: model) { count in
                    importArrivals = true
                    showToast("Added \(count) \(count == 1 ? "item" : "items")! 🛒")
                }
            }
            .sheet(isPresented: $showingHistory, onDismiss: { focused = true }) {
                ListHistoryView()
            }
            .confirmationDialog("Finish this shopping list?", isPresented: $confirmingFinish, titleVisibility: .visible) {
                Button("Finish & Archive") {
                    if model.finishList(items, context: context) {
                        burst += 1
                        showToast("Saved to History! 🛒")
                        focused = true
                    }
                }.accessibilityIdentifier("confirmFinishListButton")
                Button("Keep Shopping", role: .cancel) {}
            } message: {
                Text("Save \(items.count) items to History and start a fresh list. Unchecked items are kept in the archive too.")
            }
            .alert("Let’s Try That Again", isPresented: Binding(get: { model.errorMessage != nil }, set: { if !$0 { model.errorMessage = nil } })) {
                Button("OK", role: .cancel) { model.errorMessage = nil }
            } message: { Text(model.errorMessage ?? "Please try again.") }
            .onAppear { focused = focusOnAppear }
            .onChange(of: allDone) { wasDone, isDone in
                if !wasDone && isDone && model.lastArchivedList == nil { burst += 1; showToast("All done! 🎉") }
            }
            .task(id: toastGeneration) {
                guard toast != nil else { return }
                do { try await Task.sleep(for: .seconds(2.2)) } catch { return }
                withAnimation(.easeOut(duration: 0.16)) { toast = nil }
                importArrivals = false
            }
            .shopListStyle()
        }.shopListStyle()
    }

    private var addBar: some View {
        VStack(spacing: Theme.Space.small) {
            if let notice = model.notice {
                Text(notice).font(Theme.Typography.caption).foregroundStyle(Theme.secondaryText)
                    .accessibilityAddTraits(.updatesFrequently)
            }
            Group {
                if typeSize.isAccessibilitySize {
                    VStack(spacing: Theme.Space.medium) {
                        entryField
                        HStack {
                            cameraButton
                            Spacer()
                            PillButton(title: "Add", symbol: "arrow.up", kind: .primary) { addTyped() }
                                .disabled(entryIsEmpty).accessibilityLabel("Add typed items")
                                .accessibilityIdentifier("addItemButton")
                        }
                    }
                } else {
                    HStack(spacing: Theme.Space.small) {
                        cameraButton
                        entryField
                        MarketCircleButton(symbol: "arrow.up", label: "Add typed items", kind: .primary) { addTyped() }
                            .disabled(entryIsEmpty).accessibilityIdentifier("addItemButton")
                    }
                }
            }
        }
        .padding(Theme.Space.medium)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.pill))
        .shadow(color: .black.opacity(Theme.shadowOpacity), radius: Theme.shadowRadius, y: 3)
        .padding(.horizontal, Theme.Space.regular).padding(.vertical, Theme.Space.small)
        .background(Theme.background)
    }

    private var entryIsEmpty: Bool { model.entryText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    private var entryField: some View {
        RapidEntryField(text: $model.entryText, focused: $focused) { addTyped() }
            .padding(.horizontal, Theme.Space.medium).padding(.vertical, Theme.Space.small)
            .background(Theme.background, in: RoundedRectangle(cornerRadius: Theme.Radius.field))
    }
    private var cameraButton: some View {
        MarketCircleButton(symbol: "camera.fill", label: "Add items from a photo") {
            focused = false
            showingImport = true
        }.accessibilityIdentifier("photoImportButton")
    }
    private func addTyped() {
        importArrivals = false
        withAnimation(reduceMotion ? nil : Theme.animation(reduceMotion: false)) { model.addTyped(existing: items, context: context) }
        focused = true
    }
    private func row(_ item: ShoppingItem, isLast: Bool = true) -> some View {
        ItemRow(item: item, imported: importArrivals, onToggle: {
            withAnimation(reduceMotion ? nil : Theme.animation(reduceMotion: false)) {
                if model.toggle(item, context: context) != nil {
                    burst += 1
                    showToast("All done! 🎉")
                }
            }
        }, onEdit: { edit(item) }, onDelete: { model.delete([item], context: context) })
        .listRowInsets(EdgeInsets(top: 0, leading: Theme.Space.regular,
                                 bottom: 0, trailing: Theme.Space.regular))
        .listRowBackground(
            UnevenRoundedRectangle(bottomLeadingRadius: isLast ? Theme.Radius.card : 0,
                                   bottomTrailingRadius: isLast ? Theme.Radius.card : 0)
                .fill(Theme.surface)
                .shadow(color: .black.opacity(Theme.shadowOpacity), radius: Theme.shadowRadius, y: 3)
        )
    }
    private func edit(_ item: ShoppingItem) { focused = false; editingItem = item }
    private func showToast(_ message: String) {
        toastGeneration = UUID()
        withAnimation(.easeOut(duration: 0.16)) { toast = message }
        UIAccessibility.post(notification: .announcement, argument: message)
    }
}
