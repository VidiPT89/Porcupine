import XCTest

final class PorcupineUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-uiTesting"]
    }

    private func button(_ id: String) -> XCUIElement { app.buttons[id] }

    private func startFirstLevel() {
        app.launch()
        XCTAssertTrue(button("home.play").waitForExistence(timeout: 10))
        button("home.play").tap()
        XCTAssertTrue(button("map.start").waitForExistence(timeout: 5))
        button("map.start").tap()
        XCTAssertTrue(button("game.pause").waitForExistence(timeout: 8))
    }

    func testPresentationShowsTheCreditsAndOpensTheHomeScreen() {
        app.launchArguments.append("-showSplash")
        app.launch()
        XCTAssertTrue(app.staticTexts["Developed by David Arsénio Martins"].waitForExistence(timeout: 5))
        // The two addresses fade in after the name, as links.
        XCTAssertTrue(app.descendants(matching: .any)["splash.site"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.descendants(matching: .any)["splash.github"].waitForExistence(timeout: 3))
        XCTAssertTrue(button("home.play").waitForExistence(timeout: 15), "the presentation should give way to the home screen by itself")
    }

    func testStartPauseAndLeaveALevel() {
        startFirstLevel()
        button("game.pause").tap()
        XCTAssertTrue(button("pause.resume").waitForExistence(timeout: 3))
        button("pause.resume").tap()
        XCTAssertFalse(button("pause.resume").waitForExistence(timeout: 1))
        button("game.pause").tap()
        XCTAssertTrue(button("pause.exit").waitForExistence(timeout: 3))
        button("pause.exit").tap()
        XCTAssertTrue(button("map.start").waitForExistence(timeout: 5))
    }

    func testRestartingALevel() {
        startFirstLevel()
        button("game.pause").tap()
        XCTAssertTrue(button("pause.restart").waitForExistence(timeout: 3))
        button("pause.restart").tap()
        XCTAssertTrue(button("game.pause").waitForExistence(timeout: 5))
        XCTAssertFalse(button("pause.resume").exists, "a restarted level starts running")
    }

    func testChangingTheLanguage() {
        app.launch()
        XCTAssertTrue(button("home.settings").waitForExistence(timeout: 10))
        XCTAssertEqual(button("home.play").label, "Play")
        button("home.settings").tap()
        let portuguese = app.buttons["Português (PT-PT)"]
        XCTAssertTrue(portuguese.waitForExistence(timeout: 5))
        portuguese.tap()
        XCTAssertTrue(app.staticTexts["Definições"].waitForExistence(timeout: 3), "the screen changes language at once")
        button("settings.close").tap()
        XCTAssertTrue(button("home.play").waitForExistence(timeout: 5))
        XCTAssertEqual(button("home.play").label, "Jogar")
    }

    func testChangingTheAppearance() {
        app.launch()
        XCTAssertTrue(button("home.settings").waitForExistence(timeout: 10))
        button("home.settings").tap()
        let dark = app.buttons["Dark"]
        XCTAssertTrue(dark.waitForExistence(timeout: 5))
        dark.tap()
        XCTAssertTrue(dark.isSelected)
        app.buttons["Light"].tap()
        XCTAssertTrue(app.buttons["Light"].isSelected)
        app.buttons["System"].tap()
        XCTAssertTrue(app.buttons["System"].isSelected)
        button("settings.close").tap()
        XCTAssertTrue(button("home.play").waitForExistence(timeout: 5))
    }
}
