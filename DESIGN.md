# The Jot & Shop market theme

Basil green, roasted tangerine, warm cream, and a smiling basket make the app feel like a friendly farmers market. Pastels belong on category surfaces; darker inks carry the text and controls. Dark mode uses warm charcoal and brighter inks. SF Rounded, 18–28pt corners, and generous tap targets keep the visual language consistent.

## Palette

| Token | Light | Dark | Use |
| --- | --- | --- | --- |
| Primary | `#246341` | `#A6DCB2` | Titles, focus, add button |
| Accent | `#AD3F20` | `#FFAD8B` | Camera and import button |
| Background | `#FFF9EE` | `#242521` | Warm cream / charcoal |
| Surface | `#FFFFFF` | `#30332D` | Cards and floating entry bar |
| Text | `#293B2D` | `#F6F1E7` | Main text |
| Secondary text | `#5E675B` | `#C2C8B9` | Quantities and hints |
| Success | `#DCEE9B` | `#485B2F` | Sunny checked states and messages |

Produce is green, Dairy sky blue, Meat & Seafood coral, Bakery golden yellow, Pantry tan, Frozen icy teal, Household lavender, and Other soft gray. Every category has an adaptive surface color and a separate ink color.

The semantic palette audit covers 62 foreground/background combinations in both modes, including checked and disabled states, with a minimum contrast of **4.99:1**, above the 4.5:1 AA requirement for normal text. Pastel decorations are not used as low-contrast text. Disabled actions remain readable.

```sh
# Audit the actual checked-in colors, including edits made in Xcode:
python3 tools/generate_palette.py --audit-only

# Recreate the catalog from the palette constants (overwrites color edits):
python3 tools/generate_palette.py
```

## Updated files, one by one

| File | Responsibility |
| --- | --- |
| [Theme.swift](ShopList/Theme/Theme.swift) | Semantic colors, rounded/scalable typography, spacing, corner radii, category styles, greetings, and motion tokens |
| [Assets.xcassets](ShopList/Resources/Assets.xcassets) | 28 light/dark named colors, actual app icon, adaptive launch logo |
| [ShoppingListView.swift](ShopList/Views/ShoppingListView.swift) | Rounded title and greeting, colored category cards, floating entry pill, completion/import messages |
| [RapidEntryField.swift](ShopList/Views/RapidEntryField.swift) | Rounded UIKit text font, themed text/cursor/placeholder; existing Return and paste behavior |
| [PhotoImportView.swift](ShopList/Views/PhotoImportView.swift) | Warm source/reading screens, friendly error presentation, successful-import feedback callback |
| [ImportReviewView.swift](ShopList/Views/ImportReviewView.swift) | Individual review cards, round selection controls, live count badge, full-width rounded import button |
| [EditItemView.swift](ShopList/Views/EditItemView.swift) | Clearly labeled name/quantity/unit fields, category picker, matching form surfaces, and Save pill |
| [ListHistoryView.swift](ShopList/Views/ListHistoryView.swift) | Dated history cards and read-only past-list detail, using the same category palette |
| [ShopListApp.swift](ShopList/ShopListApp.swift) | Theme at the app root and matching store-opening illustration |
| [CategoryCard.swift](ShopList/Views/Components/CategoryCard.swift) | Pastel card header, SF Symbol badge, reusable item count badge |
| [ItemRow.swift](ShopList/Views/Components/ItemRow.swift) | Large round checkbox, visible category-colored pencil button, arrival animation, original swipe/menu/VoiceOver actions |
| [PillButton.swift](ShopList/Views/Components/PillButton.swift) | Reusable pill and circular button styles, readable disabled state, press feedback |
| [ConfettiView.swift](ShopList/Views/Components/ConfettiView.swift) | Reusable 22-particle SwiftUI burst and accessible message component |
| [ShopListLogo.swift](ShopList/Views/Components/ShopListLogo.swift) | SF Symbol basket with a simple SwiftUI smile; shared with icon exporter |
| [EmptyBasketView.swift](ShopList/Views/Components/EmptyBasketView.swift) | “Your basket is empty!” illustration and warm copy |
| [ScreenPreviews.swift](ShopList/Views/ScreenPreviews.swift) | 27 previews covering home, empty, photo, review, reading, editor, launch, history, and past-list detail in three configurations |
| [LaunchScreen.storyboard](ShopList/Resources/LaunchScreen.storyboard) | Centered adaptive logo on the named background color |
| [Info.plist](ShopList/Info.plist) | Launch storyboard declaration; existing permission explanations retained |
| [generate_project.py](tools/generate_project.py) | Includes theme, components, assets, and launch resources in the checked-in Xcode project |

The original `ShoppingItem` model, parser, classifier, and OCR service remain unchanged. History adds a separate `ArchivedShoppingList` entity, `ListHistoryService`, and archive/Undo behavior in the list view model. Category grouping, quantities, import review, keyboard entry, and item editing remain available. Duplicate detection applies only to the current list.

The History pill replaces the decorative logo in the home toolbar. The **List actions** menu contains **Finish list** and **Clear completed**. Finishing automatically on the last check leaves the existing completion celebration intact and shows an **Undo finish** action above the empty-state illustration. Archived lists preserve their original completion status and have no editing controls.

## Motion and accessibility

- Checkboxes use a quick spring and `.symbolEffect(.bounce)`. Rows fade/pop on arrival and slide as the native list moves them into Done. Photo-import arrivals also travel a short distance up into their cards.
- All-complete feedback uses a **0.32s** particle burst. The message stays readable for 2.2 seconds; it does not block touches. Successful imports show “Added N items! 🛒”. These messages are also announced to VoiceOver.
- With Reduce Motion, springs become **0.16s fades**, offsets/scales are disabled, symbol effects stop, and confetti is suppressed. Feedback messages remain available.
- To inspect Reduce Motion, enable it in Simulator Settings → Accessibility → Motion. SwiftUI reads this system setting rather than a preview override.
- The add bar stacks the field above its buttons at accessibility text sizes. Text wraps inside list/review cards and keeps native scrolling, keyboard dismissal, swipe actions, and VoiceOver labels/actions.
- Open `ScreenPreviews.swift` in Xcode’s canvas for light, dark, and `.accessibility5` previews. Production still opens the keyboard on launch; previews deliberately leave it closed to expose the complete screen.

## Icon and launch artwork

The app already includes a **1024×1024 PNG app icon** and light/dark launch logos, rendered directly from `ShopListLogo`. The system applies the icon’s outer corner mask. To change the artwork, edit that SwiftUI component; to change its palette, edit the catalog.

Run these commands from the repository root on an Apple Silicon Mac with Xcode:

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun swiftc \
  -parse-as-library -target arm64-apple-macosx13.0 \
  ShopList/Views/Components/ShopListLogo.swift tools/export_icon.swift \
  -o /tmp/shoplist-export-icon
/tmp/shoplist-export-icon
```

On an Intel Mac, substitute `x86_64-apple-macosx13.0` for the target. The exporter uses only SwiftUI, AppKit, and Foundation, reads catalog colors, and writes the PNGs and manifests into `AppIcon.appiconset` and `LaunchLogo.imageset`. Keep launch screen changes in sync with [Apple’s launch-screen configuration](https://developer.apple.com/documentation/xcode/specifying-your-apps-launch-screen/).

## Validation and screenshots

Xcode 26.1.1, iPhone 16e Simulator, iOS 26.1: **23 unit tests and 7 UI tests passed**. Coverage includes shopping, editing, OCR, Accessibility 5, history navigation, automatic/manual archiving, Undo, duplicate names across trips, on-disk migration, and archive persistence after reopening the store. The original `ShoppingItem`, parser, classifier, and OCR service retain their existing behavior; history is an additional SwiftData entity.

| Screen | Light | Dark | Largest text |
| --- | --- | --- | --- |
| Home | [Screenshot](docs/screenshots/home-light.png) | [Screenshot](docs/screenshots/home-dark.png) | [Light](docs/screenshots/home-light-accessibility5.png) / [Dark](docs/screenshots/home-dark-accessibility5.png) |
| Review | [Screenshot](docs/screenshots/review-light.png) | [Screenshot](docs/screenshots/review-dark.png) | [Light](docs/screenshots/review-light-accessibility5.png) / [Dark](docs/screenshots/review-dark-accessibility5.png) |

These are Simulator captures. The system’s navigation chrome varies by iOS version; the theme and controls support the iOS 17 deployment target. Largest text uses native scrolling rather than squeezing or clipping item text.
