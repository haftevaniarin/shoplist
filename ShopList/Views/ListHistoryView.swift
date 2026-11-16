import SwiftUI
import SwiftData

struct ListHistoryView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \ArchivedShoppingList.completedAt, order: .reverse) private var lists: [ArchivedShoppingList]

    var body: some View {
        NavigationStack {
            List {
                if lists.isEmpty {
                    ContentUnavailableView {
                        Label("Your shops live here", systemImage: "clock.arrow.circlepath")
                            .font(Theme.Typography.navigation).foregroundStyle(Theme.primary)
                    } description: {
                        Text("Finish your current list and we’ll save it here, ready to look back on.")
                            .font(Theme.Typography.body).foregroundStyle(Theme.secondaryText)
                    }.listRowBackground(Color.clear)
                }
                ForEach(lists) { list in
                    Section {
                        NavigationLink {
                            ArchivedListDetailView(list: list)
                        } label: {
                            HStack(spacing: Theme.Space.medium) {
                                Image(systemName: "basket.fill").font(Theme.Typography.heading)
                                    .foregroundStyle(Theme.primary)
                                    .frame(width: 44, height: 44)
                                    .background(Theme.category(.produce).fill, in: RoundedRectangle(cornerRadius: Theme.Radius.field))
                                    .accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: Theme.Space.small) {
                                    Text(list.completedAt, format: .dateTime.month(.abbreviated).day().year())
                                        .font(Theme.Typography.heading).foregroundStyle(Theme.text)
                                    Text("\(list.title) · \(list.completedAt.formatted(date: .omitted, time: .shortened))")
                                        .font(Theme.Typography.detail).foregroundStyle(Theme.secondaryText)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                Spacer(minLength: 0)
                                CountBadge(count: list.itemCount)
                            }.padding(.vertical, Theme.Space.small)
                        }
                        .accessibilityLabel("\(list.title), \(list.completedAt.formatted(date: .complete, time: .shortened)), \(list.itemCount) items")
                        .accessibilityIdentifier("history-list-\(list.id)")
                    }.listRowBackground(Theme.surface)
                }
            }
            .listStyle(.insetGrouped).listSectionSpacing(Theme.Space.medium)
            .scrollContentBackground(.hidden)
            .navigationTitle("History").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("History").font(Theme.Typography.heading).foregroundStyle(Theme.primary)
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }.accessibilityIdentifier("closeHistoryButton")
                }
            }
            .shopListStyle()
        }.shopListStyle()
    }
}

struct ArchivedListDetailView: View {
    let list: ArchivedShoppingList
    @State private var items: [ArchivedShoppingItem] = []
    @State private var loadError = false
    @State private var loading = true

    var body: some View {
        Group {
            if loading { ProgressView("Opening your past shop…") }
            else if loadError {
                ContentUnavailableView {
                    Label("Couldn’t open this list", systemImage: "archivebox")
                } description: {
                    Text("Your archive is still saved. Please go back and try opening it again.")
                }
            } else {
                List {
                    Section {
                        VStack(alignment: .leading, spacing: Theme.Space.small) {
                            Text(list.title).font(Theme.Typography.navigation).foregroundStyle(Theme.primary)
                            Text("Finished \(list.completedAt.formatted(date: .abbreviated, time: .shortened))")
                                .font(Theme.Typography.detail).foregroundStyle(Theme.secondaryText)
                            Text("Started \(list.startedAt.formatted(date: .abbreviated, time: .shortened)) · \(items.count) items")
                                .font(Theme.Typography.caption).foregroundStyle(Theme.secondaryText)
                        }.padding(.vertical, Theme.Space.small)
                    }.listRowBackground(Color.clear)
                    ForEach(GroceryCategory.allCases) { category in
                        let categoryItems = items.filter { $0.itemCategory == category }
                        if !categoryItems.isEmpty {
                            Section {
                                CategoryCard(category: category, count: categoryItems.count)
                                    .listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
                                ForEach(categoryItems) { item in
                                    HStack(spacing: Theme.Space.medium) {
                                        Image(systemName: item.isChecked ? "checkmark.circle.fill" : "circle")
                                            .font(Theme.Typography.navigation).foregroundStyle(Theme.category(category).ink)
                                            .accessibilityHidden(true)
                                        VStack(alignment: .leading, spacing: Theme.Space.tiny) {
                                            Text(item.name).font(Theme.Typography.body).foregroundStyle(Theme.text)
                                                .fixedSize(horizontal: false, vertical: true)
                                            Text(item.quantityDescription).font(Theme.Typography.detail).foregroundStyle(Theme.secondaryText)
                                        }
                                    }.padding(.vertical, Theme.Space.small)
                                        .accessibilityElement(children: .ignore)
                                        .accessibilityLabel("\(item.name), \(item.quantityDescription), \(item.isChecked ? "Bought" : "Not checked")")
                                        .accessibilityIdentifier("archived-item-\(ItemParser.normalizedName(item.name))")
                                        .listRowBackground(Theme.surface)
                                }
                            }.listRowSeparator(.hidden)
                        }
                    }
                }.listStyle(.insetGrouped).listSectionSpacing(Theme.Space.regular)
                    .scrollContentBackground(.hidden)
            }
        }
        .navigationTitle("Past Shop").navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Past Shop").font(Theme.Typography.heading).foregroundStyle(Theme.primary)
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
        }
        .task {
            do { items = try list.contents() } catch { loadError = true }
            loading = false
        }
        .shopListStyle()
    }
}
