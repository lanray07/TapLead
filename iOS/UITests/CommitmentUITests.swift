import XCTest

final class CommitmentUITests: XCTestCase {
    func testSwitchOwnerAndReviewConnection() {
        let app = XCUIApplication()
        app.launchArguments = ["--demo"]
        app.launch()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Send the proposal")).firstMatch.waitForExistence(timeout: 5))
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Waiting on them")).firstMatch.tap()
        let meeting = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Confirm the meeting date")).firstMatch
        XCTAssertTrue(meeting.waitForExistence(timeout: 5))
        meeting.tap()
        XCTAssertTrue(app.staticTexts["James Wilson"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Sarah Chen"].exists)
    }

    func testRecordAndCompletePromise() {
        let app = XCUIApplication()
        app.launchArguments = ["--demo", "--empty-promises"]
        app.launch()
        app.descendants(matching: .any)["open-commitments"].firstMatch.tap()
        app.buttons["Add commitment"].tap()
        app.buttons["commitment-connection"].tap()
        app.buttons["Sarah Chen"].tap()
        let action = app.descendants(matching: .any)["commitment-action"].firstMatch
        action.tap()
        action.typeText("Send the proposal")
        let note = app.descendants(matching: .any)["commitment-note"].firstMatch
        if !note.isHittable { app.swipeUp() }
        note.tap()
        note.typeText("Sarah requested a proposal after our meeting")
        app.buttons["Save"].tap()
        XCTAssertTrue(app.staticTexts["Send the proposal"].waitForExistence(timeout: 5))
        let complete = app.buttons["Record completion"]
        if !complete.isHittable { app.swipeUp() }
        complete.tap()
        let evidence = app.descendants(matching: .any)["commitment-evidence"].firstMatch
        evidence.tap()
        evidence.typeText("Proposal delivered by email")
        app.buttons["Save"].tap()
        XCTAssertTrue(app.staticTexts["Proposal delivered by email"].waitForExistence(timeout: 5))
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Commitment-completed-with-evidence"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}
