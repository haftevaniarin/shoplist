import SwiftUI

struct ImportReviewView: View {
    @Bindable var model: PhotoImportViewModel
    let existingNames: [String]
    let onImport: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private var count: Int { model.itemsToImport(existingNames: existingNames).count }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: Theme.Space.medium) {
                    HStack {
                        Text("Looking good!").font(Theme.Typography.navigation).foregroundStyle(Theme.primary)
                        Spacer(minLength: Theme.Space.small)
                        CountBadge(count: count)
                    }
                    Text("Check the text and quantities. Tap a line to edit it; uncheck anything you don’t want.")
                        .font(Theme.Typography.detail).foregroundStyle(Theme.secondaryText)
                }.padding(.vertical, Theme.Space.small)
            }.listRowBackground(Color.clear)
            ForEach($model.candidates) { $candidate in
                Section {
                    HStack(alignment: .top, spacing: Theme.Space.medium) {
                        Button {
                            withAnimation(Theme.animation(reduceMotion: reduceMotion)) { candidate.isSelected.toggle() }
                        } label: {
                            RoundCheckbox(checked: candidate.isSelected)
                                .frame(minWidth: Theme.minimumTapSize, minHeight: Theme.minimumTapSize)
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel("Include \(candidate.text)")
                        .accessibilityValue(candidate.isSelected ? "Selected" : "Not selected")
                        VStack(alignment: .leading, spacing: Theme.Space.small) {
                            TextField("Item and quantity", text: $candidate.text, axis: .vertical)
                                .font(Theme.Typography.body).foregroundStyle(Theme.text)
                                .accessibilityLabel("Edit detected item")
                                .padding(Theme.Space.medium)
                                .background(Theme.background, in: RoundedRectangle(cornerRadius: Theme.Radius.field))
                            let parsed = ItemParser.parseTyped(candidate.text)
                            if parsed.isEmpty {
                                Text("Give this one a name with at least two characters.")
                                    .font(Theme.Typography.caption).foregroundStyle(Theme.error)
                            } else {
                                Text(parsed.map { $0.category.rawValue }.joined(separator: ", "))
                                    .font(Theme.Typography.caption).foregroundStyle(Theme.secondaryText)
                            }
                        }
                    }.padding(.vertical, Theme.Space.small)
                }.listRowBackground(Theme.surface)
            }
            Section {
                Text("Duplicates and empty lines are skipped, including after edits.")
                    .font(Theme.Typography.caption).foregroundStyle(Theme.secondaryText)
            }.listRowBackground(Color.clear)
        }
        .listStyle(.insetGrouped).listSectionSpacing(Theme.Space.medium)
        .listRowSeparator(.hidden).scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            Button(action: onImport) {
                Label("Add \(count) \(count == 1 ? "item" : "items")", systemImage: "basket.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(PillButtonStyle()).disabled(count == 0)
            .accessibilityLabel("Add \(count) \(count == 1 ? "item" : "items")")
            .accessibilityIdentifier("confirmImportButton")
            .padding(Theme.Space.regular).background(Theme.background)
        }.shopListStyle()
    }
}
