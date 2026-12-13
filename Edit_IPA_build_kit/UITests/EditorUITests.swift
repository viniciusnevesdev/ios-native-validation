import XCTest

final class EditorUITests: XCTestCase {
    func testLiveRadiusAndScrollableSelection() throws {
        continueAfterFailure=false
        let app=XCUIApplication()
        app.launchArguments=["--ui-test","--ui-test-reset"]
        app.launch()
        let row=app.buttons["canvas.home.task2"]
        let canvas=app.scrollViews["canvas.scroll"]
        XCTAssertTrue(canvas.waitForExistence(timeout:15))
        for _ in 0..<4 {if row.isHittable {break};canvas.swipeUp()}
        XCTAssertTrue(row.isHittable)
        row.tap()
        let slider=app.sliders["editor.slider"]
        XCTAssertTrue(slider.waitForExistence(timeout:10))
        XCTAssertTrue(row.isHittable)
        let original=row.value as? String
        XCTAssertEqual(original,"18.00")
        // The actual selected component exposes its resolved value, not the input's value.
        slider.adjust(toNormalizedSliderPosition:0.88)
        let changed=NSPredicate(format:"value != %@",original ?? "")
        expectation(for:changed,evaluatedWith:row)
        waitForExpectations(timeout:10)
        XCTAssertTrue(app.buttons["editor.save"].exists)
        XCTAssertTrue(app.buttons["Original"].exists)
        app.buttons["Original"].tap()
        XCTAssertEqual(row.value as? String,original)
        app.buttons["Editado"].tap()
        XCTAssertNotEqual(row.value as? String,original)
        app.buttons["editor.save"].tap()
        XCTAssertFalse(app.buttons["editor.save"].exists)
        let attachment=XCTAttachment(screenshot:app.screenshot())
        attachment.name="Live editor after saving"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
