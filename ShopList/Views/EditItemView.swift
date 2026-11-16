import SwiftUI
import SwiftData

struct EditItemView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    let item: ShoppingItem
    let model: ShoppingListViewModel
    @State private var name: String
    @State private var quantity: Double
    @State private var unit: String
    @State private var category: GroceryCategory
    @State private var validation: String?

    init(item: ShoppingItem, model: ShoppingListViewModel) {
        self.item = item
        self.model = model
        _name = State(initialValue: item.name)
        _quantity = State(initialValue: item.quantity)
        _unit = State(initialValue: item.unit ?? "")
        _category = State(initialValue: item.itemCategory)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Label("Make it just right", systemImage: "pencil.and.outline")
                        .font(Theme.Typography.heading).foregroundStyle(Theme.primary)
                }.listRowBackground(Color.clear)
                Section {
                    editorField("Name") {
                        TextField("Item name", text: $name)
                            .accessibilityLabel("Item name").accessibilityIdentifier("editNameField")
                    }
                    editorField("Quantity") {
                        TextField("Quantity", value: $quantity, format: .number)
                            .keyboardType(.decimalPad).accessibilityLabel("Quantity")
                            .accessibilityIdentifier("editQuantityField")
                    }
                    editorField("Unit (optional)") {
                        TextField("For example, kg or packs", text: $unit)
                            .accessibilityLabel("Unit").accessibilityIdentifier("editUnitField")
                    }
                    Picker("Category", selection: $category) {
                        ForEach(GroceryCategory.allCases) { Text($0.rawValue).tag($0) }
                    }.accessibilityIdentifier("editCategoryPicker")
                } header: {
                    Text("Item details").font(Theme.Typography.caption).foregroundStyle(Theme.secondaryText)
                }.listRowBackground(Theme.surface)
                if let validation {
                    Text(validation).font(Theme.Typography.detail).foregroundStyle(Theme.error)
                        .listRowBackground(Theme.surface)
                }
            }
            .scrollContentBackground(.hidden).background(Theme.background)
            .font(Theme.Typography.body)
            .navigationTitle("Edit Item")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Edit Item").font(Theme.Typography.heading).foregroundStyle(Theme.primary)
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.accessibilityIdentifier("cancelItemEditButton")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard trimmed.count >= 2, quantity.isFinite, quantity > 0 else {
                            validation = "Enter a name of at least two characters and a quantity greater than zero."
                            return
                        }
                        item.name = trimmed
                        item.quantity = quantity
                        item.unit = unit.trimmingCharacters(in: .whitespaces).isEmpty ? nil : unit.trimmingCharacters(in: .whitespaces)
                        item.category = category.rawValue
                        if model.save(context) { dismiss() }
                        else { validation = model.errorMessage }
                    }
                    .buttonStyle(PillButtonStyle(kind: .soft, compact: true))
                    .accessibilityIdentifier("saveItemEditButton")
                }
            }
            .shopListStyle()
        }
        .shopListStyle()
    }

    private func editorField<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Theme.Space.small) {
            Text(label).font(Theme.Typography.caption).foregroundStyle(Theme.secondaryText)
                .accessibilityHidden(true)
            content().frame(minHeight: Theme.minimumTapSize)
        }.padding(.vertical, Theme.Space.small)
    }
}
