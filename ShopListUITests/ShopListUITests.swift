import XCTest

final class ShopListUITests: XCTestCase {
    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing"]
        app.launch()
        return app
    }

    func testAddCheckAndDelete() {
        let app = launch()
        let input = app.textFields["newItemField"]
        XCTAssertTrue(input.waitForExistence(timeout: 10))
        input.tap()
        input.typeText("2 milk\n")
        let milk = app.buttons["item-milk"]
        XCTAssertTrue(milk.waitForExistence(timeout: 5))
        // Return keeps focus: a second item can be entered immediately.
        input.typeText("bread\n")
        XCTAssertTrue(app.buttons["item-bread"].waitForExistence(timeout: 5))
        milk.tap()
        XCTAssertTrue(app.staticTexts["Done (1)"].waitForExistence(timeout: 5))
        XCTAssertEqual(milk.value as? String, "Completed")
        // The taller cards can put Done below the visible area while typing.
        scrollVisibleList(app: app, input: input)
        milk.swipeLeft()
        app.buttons["Delete"].firstMatch.tap()
        XCTAssertFalse(milk.exists)
        XCTAssertTrue(app.buttons["item-bread"].exists)
    }

    func testSimulatorSampleRequiresReviewAndConfirmation() {
        let app = launch()
        app.buttons["photoImportButton"].tap()
        let sample = app.buttons["sampleNoteChoice"].firstMatch
        XCTAssertTrue(sample.waitForExistence(timeout: 5))
        sample.tap()
        let confirm = app.buttons["confirmImportButton"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        XCTAssertEqual(confirm.label, "Add 8 items")
        capture("Review-Light", app: app)
        XCTAssertFalse(app.buttons["item-milk"].exists)
        confirm.tap()
        XCTAssertTrue(app.buttons["item-milk"].waitForExistence(timeout: 5))
        capture("Home-Light", app: app)
    }

    func testWholeListCompletionShowsCelebration() {
        let app = launch()
        let field = app.textFields["newItemField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("milk\n")
        let row = app.buttons["item-milk"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        let toast = app.descendants(matching: .any)["marketToast"].firstMatch
        XCTAssertTrue(toast.waitForExistence(timeout: 1))
        XCTAssertEqual(toast.label, "All done! 🎉")
        XCTAssertFalse(row.exists)
        XCTAssertTrue(app.buttons["undoArchiveButton"].exists)
    }

    func testCompletedListsAppearInHistoryAndNamesCanBeReused() {
        let app = launch()
        let field = app.textFields["newItemField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("2 milk\n")
        app.buttons["item-milk"].tap()
        app.buttons["historyButton"].tap()
        let histories = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "history-list-"))
        XCTAssertTrue(histories.firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(histories.count, 1)
        histories.firstMatch.tap()
        let archivedMilk = app.descendants(matching: .any)["archived-item-milk"].firstMatch
        XCTAssertTrue(archivedMilk.waitForExistence(timeout: 5))
        XCTAssertEqual(archivedMilk.label, "milk, 2 ×, Bought")
        app.navigationBars["Past Shop"].buttons["BackButton"].tap()
        app.buttons["closeHistoryButton"].tap()
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("3 milk\n")
        XCTAssertTrue(app.buttons["item-milk"].waitForExistence(timeout: 5))
        app.buttons["item-milk"].tap()
        app.buttons["historyButton"].tap()
        XCTAssertTrue(histories.firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(histories.count, 2)
    }

    func testManualFinishAndUndoPreserveTheCurrentList() {
        let app = launch()
        let field = app.textFields["newItemField"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("milk, bread\n")
        app.buttons["listActionsButton"].tap()
        app.buttons["finishListButton"].firstMatch.tap()
        app.buttons["confirmFinishListButton"].firstMatch.tap()
        let undo = app.buttons["undoArchiveButton"]
        XCTAssertTrue(undo.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["item-milk"].exists)
        undo.tap()
        let milk = app.buttons["item-milk"]
        XCTAssertTrue(milk.waitForExistence(timeout: 5))
        XCTAssertEqual(milk.value as? String, "To buy")
        XCTAssertTrue(app.buttons["item-bread"].exists)
        app.buttons["historyButton"].tap()
        let histories = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "history-list-"))
        XCTAssertEqual(histories.count, 0)
    }

    func testVisibleEditButtonSavesDetailsAndCancelKeepsSavedItem() {
        let app = launch()
        let entry = app.textFields["newItemField"]
        XCTAssertTrue(entry.waitForExistence(timeout: 10))
        entry.tap()
        entry.typeText("2 milk\n")
        let edit = app.buttons["edit-item-milk"]
        XCTAssertTrue(edit.waitForExistence(timeout: 5))
        edit.tap()

        let name = app.textFields["editNameField"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        replaceText(name, with: "bagels")
        replaceText(app.textFields["editQuantityField"], with: "3")
        replaceText(app.textFields["editUnitField"], with: "packs")
        app.buttons["editCategoryPicker"].tap()
        app.buttons["Bakery"].tap()
        app.buttons["saveItemEditButton"].tap()

        let saved = app.buttons["item-bagels"]
        XCTAssertTrue(saved.waitForExistence(timeout: 5))
        XCTAssertEqual(saved.label, "bagels, 3 packs")
        XCTAssertEqual(saved.value as? String, "To buy")
        XCTAssertFalse(app.buttons["item-milk"].exists)
        let category = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Bakery, 1 item")).firstMatch
        XCTAssertTrue(category.exists)

        app.buttons["edit-item-bagels"].tap()
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        replaceText(name, with: "croissants")
        app.buttons["cancelItemEditButton"].tap()
        XCTAssertTrue(saved.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["item-croissants"].exists)
    }

    func testLargestDynamicTypeKeepsEntryAndReviewUsable() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        let input = app.textFields["newItemField"]
        XCTAssertTrue(input.waitForExistence(timeout: 10))
        XCTAssertGreaterThan(input.frame.height, 60)
        XCTAssertTrue(app.buttons["photoImportButton"].isHittable)
        capture("Home-Accessibility5", app: app)
        app.buttons["photoImportButton"].tap()
        let choices = app.buttons.matching(identifier: "sampleNoteChoice")
        XCTAssertTrue(choices.firstMatch.waitForExistence(timeout: 5))
        choices.element(boundBy: choices.count - 1).tap()
        let confirm = app.buttons["confirmImportButton"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        XCTAssertTrue(confirm.isHittable)
        XCTAssertEqual(confirm.label, "Add 8 items")
        capture("Review-Accessibility5", app: app)
        confirm.tap()
        XCTAssertTrue(input.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["photoImportButton"].isHittable)
    }

    private func capture(_ name: String, app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func replaceText(_ field: XCUIElement, with text: String) {
        field.tap()
        let value = field.value as? String ?? ""
        let current = value == field.placeholderValue ? "" : value
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count) + text)
    }

    private func scrollVisibleList(app: XCUIApplication, input: XCUIElement) {
        let origin = app.collectionViews.firstMatch.coordinate(withNormalizedOffset: .zero)
        let start = origin.withOffset(CGVector(dx: app.frame.width / 2, dy: min(input.frame.minY - 32, 440)))
        let end = origin.withOffset(CGVector(dx: app.frame.width / 2, dy: 170))
        start.press(forDuration: 0.05, thenDragTo: end)
    }
}
