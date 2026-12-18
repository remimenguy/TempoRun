import XCTest

/// Walks through the app with demo songs, as a runner would.
@MainActor
final class RunFlowTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        // The argument domain overrides stored settings, so every test starts from the default plan.
        app.launchArguments = ["-demo", "-runPlan", ""]
        app.launch()
    }

    func testPlanToCreatedPlaylist() {
        app.buttons["Find songs"].tap()

        let create = app.buttons["Create in Apple Music"]
        XCTAssertTrue(create.waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["Runaway Baby by Bruno Mars"].exists)
        XCTAssertFalse(app.staticTexts["Uptown Funk by Mark Ronson"].exists, "A 115 BPM song does not fit 165 steps per minute")

        create.tap()
        XCTAssertTrue(app.staticTexts["Steady run 165 is in Apple Music"].waitForExistence(timeout: 5))

        app.buttons["Plan another run"].tap()
        XCTAssertTrue(app.buttons["Find songs"].waitForExistence(timeout: 5))
    }

    func testWidgetLinkStartsAPlaylistAtItsCadence() {
        app.open(URL(string: "temporun://new-playlist?cadence=172&minutes=20")!)
        XCTAssertTrue(app.buttons["Create in Apple Music"].waitForExistence(timeout: 15))
        XCTAssertEqual(app.textFields.firstMatch.value as? String, "Fast run 172")
    }

    func testDraggingTheRulerSetsTheCadence() {
        let ruler = app.sliders["Cadence"]
        XCTAssertEqual(ruler.value as? String, "165 steps per minute, Steady run")
        let middle = ruler.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        middle.press(forDuration: 0.05, thenDragTo: ruler.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 0.5)))
        XCTAssertEqual(ruler.value as? String, "190 steps per minute, Fast run")
        ruler.coordinate(withNormalizedOffset: CGVector(dx: 0.01, dy: 0.5)).tap()
        XCTAssertEqual(ruler.value as? String, "140 steps per minute, Easy run")
    }

    func testCancelReturnsToPlanning() {
        app.terminate()
        app.launchArguments.append("-slow")
        app.launch()

        app.buttons["Find songs"].tap()
        let cancel = app.buttons["Cancel"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 5))
        cancel.tap()
        XCTAssertTrue(app.buttons["Find songs"].waitForExistence(timeout: 5))
    }

    func testSearchNeedsMusic() {
        app.buttons["Pop"].tap()
        app.buttons["Rock"].tap()
        XCTAssertFalse(app.buttons["Find songs"].isEnabled)
        app.buttons["Latin"].tap()
        XCTAssertTrue(app.buttons["Find songs"].isEnabled)
    }

    func testLargestTextSizeKeepsEverythingReachable() {
        app.terminate()
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()

        XCTAssertTrue(app.buttons["Find songs"].isHittable)
        app.swipeUp()
        app.swipeUp()
        XCTAssertTrue(app.buttons["My library"].isHittable)

        app.buttons["Find songs"].tap()
        XCTAssertTrue(app.buttons["Create in Apple Music"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["Create in Apple Music"].isHittable)
    }

    func testEveryScreenPassesTheAccessibilityAudit() throws {
        try audit()

        app.buttons["Find songs"].tap()
        let create = app.buttons["Create in Apple Music"]
        XCTAssertTrue(create.waitForExistence(timeout: 15))
        try audit(behind: create)

        create.tap()
        XCTAssertTrue(app.buttons["Open in Apple Music"].waitForExistence(timeout: 5))
        try audit()
    }

    private func audit(behind pinnedButton: XCUIElement? = nil) throws {
        try app.performAccessibilityAudit(for: [.contrast, .hitRegion, .sufficientElementDescription, .trait]) { issue in
            guard issue.auditType == .contrast, let element = issue.element else { return false }
            // The audit holds the ruler to the 4.5:1 ratio for text. Its marks are graphics,
            // which need 3:1, and the cadence is also written out in large type above it.
            if element.elementType == .slider { return true }
            // Songs that have scrolled behind the pinned button can't be seen, so their
            // measured contrast means nothing.
            return pinnedButton.map { element.frame.maxY > $0.frame.minY } ?? false
        }
    }
}
