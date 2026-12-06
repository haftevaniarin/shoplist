# Jot & Shop

Native grocery list for iOS 17+, using Swift, SwiftUI, SwiftData, Vision, VisionKit, and PhotosUI. No third-party dependencies, accounts, backend, or cloud sync.

## Setup

1. Open `ShopList.xcodeproj` in Xcode 15 or newer. The project and shared **ShopList** scheme are included; no generation or package installation is required.
2. Select **ShopList** and an iPhone or iPad Simulator, then Run (⌘R).
3. For a physical device, verify the developer team and bundle identifier in `Config/App.xcconfig` match your Apple account. Document capture requires a supported physical device.
4. Run the unit and UI suites with Test (⌘U).

If your command-line tools point to the standalone tools rather than Xcode, prefix commands with `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`.

```sh
# Pure parser and classifier tests, without a Simulator:
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun swift test

# All tests; substitute an installed Simulator name if necessary:
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild \
  -project ShopList.xcodeproj -scheme ShopList \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test
```

## TestFlight

See [the TestFlight release guide](docs/TESTFLIGHT.md) for release configuration, archive/upload steps, tester notes, and remaining account and physical-device checks. Version and build numbers are managed in `Config/App.xcconfig`.

## Privacy policy website

The [standalone privacy page](privacy-site/index.html) is ready for GitHub Pages. Follow the [publishing instructions](privacy-site/README.md) to enable the included Actions workflow in this repository. It publishes only the website files at `https://haftevaniarin.github.io/shoplist/`; no separate repository or domain is needed.

## Try it

- Type `2 milk`, `milk x2`, or `eggs, bread, bananas`, then press Return. The keyboard stays open. Multiline pasted notes work too.
- Tap an item to complete it. Completed items move below the category groups into **Done**, which can be collapsed. Tap its **pencil button** to edit the name, quantity, unit, or category, then Save. Cancel discards your draft. Swipe left for Edit/Delete, or touch and hold for the same actions.
- Tap the camera, then take a document photo or choose a library image. Every import opens an editable review; nothing is added until **Add N items** is tapped.
- In the Simulator, use **Try Sample Note** in the photo flow. It reads the bundled `MockOCR.txt` fixture and exercises parsing, deduplication, review, and insertion. This fixture bypasses image recognition. To exercise actual Vision OCR, import a note image through the photo picker, or run `OCRServiceTests`, which generates a printed note image.

## List history

- Adding items builds the current shopping list. Checking its last remaining item automatically saves a dated copy to **History** and leaves a fresh, empty list for the next shop.
- Tap **History** at the top to browse past lists, newest first. Open one to see every saved item, quantity, unit, category, and bought/unchecked status. Multiple trips on the same day stay separate.
- To finish a trip with unchecked items, open **List actions (•••) → Finish list → Finish & Archive**. Those items are saved too.
- **Undo finish** restores the last list while the new list is still empty, until you add another item or close the app. Undoing automatic completion also unchecks the last item, so you can keep shopping.
- History remains on-device across app launches. Past lists are read-only and do not affect duplicate detection on a new list. Deleted items, including items removed using **Clear completed** in List actions, are not included in a later archive.

## Source map

For the visual components, adaptive palette, previews, and icon export instructions, see [DESIGN.md](DESIGN.md).

```text
ShopList.xcodeproj/                App, unit/UI targets, shared scheme
ShopList/
  ShopListApp.swift                App lifecycle and recoverable store startup
  Info.plist                      Camera/photo explanations, launch and orientations
  Models/
    ShoppingItem.swift            SwiftData persistent grocery item
    ArchivedShoppingList.swift    Dated archive with complete item snapshots
    ReviewCandidate.swift         Unsaved, selectable import draft
  Core/                           Pure functions; shared by app and Swift package
    GroceryCategory.swift         Ordered categories and SF Symbols
    ItemParser.swift              Typed/OCR parsing and name normalization
    CategoryClassifier.swift      Built-in keyword rules and override seam
  ViewModels/
    ShoppingListViewModel.swift    Save, add, toggle, archive, Undo, feedback
    PhotoImportViewModel.swift     Cancellable OCR, review, final deduplication
  Services/
    Persistence.swift             Explicit local-only ModelContainer
    ListHistoryService.swift      Atomic archive and Undo transactions
    OCRService.swift              Background Vision recognition and cancellation
    MockOCR.swift                 Simulator fixture loader
  Views/
    ShoppingListView.swift         Category groups, Done, persistent entry toolbar
    ListHistoryView.swift          History browser and read-only past-list detail
    RapidEntryField.swift         Native Return-to-add field and multiline paste
    EditItemView.swift             Draft editor for name/quantity/unit/category
    PhotoImportView.swift          Source selection, permissions, retry, progress
    DocumentScanner.swift         VisionKit delegate bridge; all scanned pages
    ImportReviewView.swift         Selection, inline editing, live import count
  Resources/MockOCR.txt            Messy sample note
ShopListTests/
  Core/                           26 OCR samples, typed input, rules, duplicates
  AppTests.swift                  Persistence and review behavior
  ListHistoryTests.swift          Migration, disk persistence, archive/Undo, separate trips
  OCRServiceTests.swift           Actual Vision OCR, blank/invalid images, cancellation
ShopListUITests/                   Shopping, edit, OCR review, history, archive/Undo
Package.swift                     Dependency-free core test runner
tools/generate_project.py         Optional deterministic project regeneration
```

## Design decisions

- `ShoppingItem` persists UUID `id`, `name`, `Double` `quantity`, optional `unit`, category raw string, `isChecked`, and `createdAt`. Double supports fractional amounts; category raw strings keep the schema simple. Unknown categories display as Other.
- Unchecked items follow grocery aisle order; creation order is preserved within each group. Completed items are separated into Done. All saves are explicit; failures roll back changes and present an error. The editor uses a draft so Cancel leaves the saved item intact.
- `ArchivedShoppingList` adds a separate SwiftData entity without changing the existing `ShoppingItem` schema. Each archive stores its start/completion dates, item count, and a Codable snapshot of all item fields. Saving the archive and removing current items happens in one transaction. History survives restarts, and old lists remain independent of future edits. An on-disk migration test verifies existing saved items are preserved.
- Typed and OCR entry share pure parsing. It strips repeated list markers, recognizes prefix/suffix quantities, fractions and common units, and splits commas/newlines (also semicolons). It discards punctuation, single-character/number-only lines, and common list headings. It preserves internal hyphens and doesn’t guess corrections for ambiguous handwriting.
- Duplicate identity is a case/diacritic/punctuation/whitespace-normalized name, independent of quantity/unit/category. First occurrence wins; duplicates within the current list are skipped, including its Done section. Quantities are not silently merged. Checked items can be unchecked while the trip is still open; archived names are available again on a new trip.
- Category matching uses whole keywords and longest phrases, with a Frozen override. Users can change an item’s category in Edit. `CategoryClassifier` accepts a normalized-name override dictionary so a future local rule editor can be added without changing the parser; v1 does not include that editor.
- OCR uses English recognition, `.accurate`, language correction, EXIF orientation, and background execution. All scanned pages are read in order. Very low recognition confidence produces a helpful blurry-photo hint; this is a heuristic, not a dedicated blur detector. Image bytes and recognized text are held in memory during the flow, rather than saved to the app’s store.
- Review drafts are independent of SwiftData. Every candidate begins selected. Edits reparse quantities and category suggestions, and deduplication runs again against the current list at confirmation. The Add button counts valid new items, including comma-separated edits.
- System `PhotosPicker` grants access only to the selected photo and does not require broad library authorization. Camera access is checked explicitly, with Settings and retry actions for denied/restricted access. Both requested usage descriptions are included in `Info.plist`.
- Standard controls, semantic colors, SF Symbols, scalable text, explicit VoiceOver labels/actions, and 44-point controls support light/dark mode and accessibility. Haptics acknowledge add, completion, and import.
- CloudKit is explicitly disabled in the centralized store configuration. Model properties have defaults or are optional, and there are no unique constraints, easing a future CloudKit migration. Enabling sync will still require entitlements, schema/migration planning, and conflict reconciliation. See [Apple’s SwiftData sync guidance](https://developer.apple.com/documentation/swiftdata/syncing-model-data-across-a-persons-devices).
- UI tests launch with `--ui-testing` to use a fresh in-memory store without changing a saved list. No production feature depends on this flag.

The display name and bundle identifier can be changed in `Config/App.xcconfig` before the first upload. The app includes a cheerful market theme and a SwiftUI-rendered basket icon. Accounts, sharing, barcode scanning, and cloud sync are outside v1.

## Validation

Built and tested with Xcode 26.1.1 on an iPhone 16e Simulator running iOS 26.1: **23 unit tests and 7 UI tests passed**. Coverage includes actual Vision OCR, importing, editing, completion feedback, Accessibility 5, automatic/manual archiving, Undo, history navigation, separate trips, and preserving an older on-disk store across the schema upgrade. Archive persistence is also verified by reopening the store. The unchanged standalone core package has **10 passing tests**. The deployment target is iOS 17; physical camera capture and hardware haptics require a device check.
