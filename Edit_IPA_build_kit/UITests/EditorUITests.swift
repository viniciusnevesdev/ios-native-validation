import XCTest
final class EditorUITests:XCTestCase {
    func testHostLifecycleAndLiveEditing() throws {
        continueAfterFailure=false
        let app=XCUIApplication()
        app.launchArguments=["--ui-test","--ui-test-reset"]
        app.launch()
        let close=app.buttons["editor.close"]
        XCTAssertFalse(close.exists)
        let settings=app.buttons["tab.settings"]
        XCTAssertTrue(settings.waitForExistence(timeout:15))
        settings.tap()
        let open=app.buttons["editor.open"]
        if !open.isHittable {app.swipeUp()}
        XCTAssertTrue(open.waitForExistence(timeout:10))
        open.tap()
        XCTAssertTrue(close.waitForExistence(timeout:10))
        app.buttons["tab.home"].tap()
        let row=app.buttons["canvas.home.task2"]
        for _ in 0..<4 {
            if row.isHittable {break}
            app.coordinate(withNormalizedOffset:CGVector(dx:0.5,dy:0.63)).press(forDuration:0.05,thenDragTo:app.coordinate(withNormalizedOffset:CGVector(dx:0.5,dy:0.29)))
        }
        XCTAssertTrue(row.isHittable,app.debugDescription)
        row.tap()
        let slider=app.sliders["editor.slider"]
        XCTAssertTrue(slider.waitForExistence(timeout:15),app.debugDescription)
        XCTAssertTrue(row.isHittable)
        let before=row.value as? String
        XCTAssertEqual(before,"18.00")
        slider.adjust(toNormalizedSliderPosition:0.88)
        expectation(for:NSPredicate(format:"value != %@",before ?? ""),evaluatedWith:row)
        waitForExpectations(timeout:10)
        let save=app.buttons["editor.save"]
        XCTAssertTrue(save.exists)
        let edited=XCTAttachment(screenshot:app.screenshot())
        edited.name="Editor with live draft";edited.lifetime = .keepAlways;add(edited)
        save.tap()
        close.tap()
        XCTAssertFalse(close.exists)
        XCTAssertTrue(app.buttons["tab.settings"].exists)
        XCTAssertFalse(app.staticTexts["INSPETOR"].exists)
        let host=XCTAttachment(screenshot:app.screenshot())
        host.name="Host without editor";host.lifetime = .keepAlways;add(host)
    }
    func testIconAndConditionalControls() throws {
        continueAfterFailure=false
        let app=XCUIApplication()
        app.launchArguments=["--ui-test","--ui-test-reset"]
        app.launch()
        app.buttons["tab.settings"].tap()
        let open=app.buttons["editor.open"]
        if !open.isHittable {app.swipeUp()}
        XCTAssertTrue(open.waitForExistence(timeout:15))
        open.tap()
        let reminders=app.buttons["canvas.settings.preferences"]
        XCTAssertTrue(reminders.waitForExistence(timeout:15))
        reminders.tap()
        app.buttons["Conteúdo"].tap()
        let icon=app.buttons["property.icon"]
        if !icon.isHittable {app.swipeUp()}
        XCTAssertTrue(icon.waitForExistence(timeout:10))
        icon.tap()
        let choose=app.buttons["editor.icon.choose"]
        XCTAssertTrue(choose.waitForExistence(timeout:10))
        choose.tap()
        let hidden=app.buttons["icon.hidden"]
        XCTAssertTrue(hidden.waitForExistence(timeout:10))
        hidden.tap()
        XCTAssertFalse(app.buttons["property.icon_size"].exists)
        XCTAssertTrue(app.buttons["editor.save"].exists)
        app.buttons["editor.discard"].tap()
        XCTAssertFalse(app.buttons["editor.save"].exists)
    }
}
