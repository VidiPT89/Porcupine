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
        XCTAssertEqual(button("home.play").label, "Play, 1-1  First Steps", "the button names the level it leads to")
        button("home.settings").tap()
        let portuguese = app.buttons["Português (PT-PT)"]
        XCTAssertTrue(portuguese.waitForExistence(timeout: 5))
        portuguese.tap()
        XCTAssertTrue(app.staticTexts["Definições"].waitForExistence(timeout: 3), "the screen changes language at once")
        button("settings.close").tap()
        XCTAssertTrue(button("home.play").waitForExistence(timeout: 5))
        XCTAssertEqual(button("home.play").label, "Jogar, 1-1  Primeiros Passos")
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

    func testModesOpenATrailOfTheDayAndAnEndlessRun() {
        app.launch()
        XCTAssertTrue(button("home.modes").waitForExistence(timeout: 10))
        button("home.modes").tap()
        XCTAssertTrue(button("modes.daily").waitForExistence(timeout: 5))
        button("modes.daily").tap()
        XCTAssertTrue(button("game.pause").waitForExistence(timeout: 8))
        button("game.pause").tap()
        button("pause.exit").tap()
        XCTAssertTrue(button("home.modes").waitForExistence(timeout: 5), "the Trail of the Day leaves to the home screen")
        button("home.modes").tap()
        XCTAssertTrue(button("modes.endless").waitForExistence(timeout: 5))
        button("modes.endless").tap()
        // Standing still, the storm arrives and the run ends by itself.
        XCTAssertTrue(button("result.retry").waitForExistence(timeout: 20))
        button("result.exit").tap()
        XCTAssertTrue(button("modes.training").waitForExistence(timeout: 5))
        button("modes.back").tap()
        XCTAssertTrue(button("home.play").waitForExistence(timeout: 5))
    }

    func testTheShowdownRushOpensOnlyAfterTheAdventure() {
        app.launch()
        XCTAssertTrue(button("home.modes").waitForExistence(timeout: 10))
        button("home.modes").tap()
        XCTAssertTrue(button("modes.training").waitForExistence(timeout: 5))
        XCTAssertFalse(button("modes.rush").exists, "the rush is closed until the Adventure is finished")
        app.terminate()

        app.launchArguments = ["-uiTesting", "-allDone"]
        app.launch()
        XCTAssertTrue(button("home.modes").waitForExistence(timeout: 10))
        button("home.modes").tap()
        XCTAssertTrue(button("modes.rush").waitForExistence(timeout: 5))
        button("modes.rush").tap()
        XCTAssertTrue(button("game.pause").waitForExistence(timeout: 8))
        button("game.pause").tap()
        button("pause.exit").tap()
        XCTAssertTrue(button("modes.rush").waitForExistence(timeout: 5), "the rush leaves to the modes screen")
    }

    func testTheShowdownRushRunsThroughAllSixAndKeepsTheTotal() {
        // Every showdown starts already won, so only the hand-over from one to the next is under test.
        app.launchArguments = ["-uiTesting", "-allDone", "-route", "rush:0", "-warp", "-felled"]
        app.launch()
        XCTAssertTrue(button("result.exit").waitForExistence(timeout: 60), "the rush never reached its result card")
        XCTAssertTrue(button("result.retry").exists)
        button("result.exit").tap()
        XCTAssertTrue(button("modes.rush").waitForExistence(timeout: 5))
        let kept = NSPredicate(format: "label BEGINSWITH %@ AND NOT (label CONTAINS %@)", "Best time: ", "No time")
        XCTAssertTrue(app.staticTexts.matching(kept).firstMatch.waitForExistence(timeout: 5), "the total of the rush was not kept")
    }

    func testTheMovesAreShownBeforeTheFirstLevelAndFromThePauseMenu() {
        app.launchArguments = ["-uiTesting", "-showMoves"]
        startFirstLevel()
        XCTAssertTrue(button("moves.close").waitForExistence(timeout: 5), "the first level opens on the card of moves")
        button("moves.close").tap()
        XCTAssertFalse(button("pause.resume").waitForExistence(timeout: 2), "closing the card starts the run")
        button("game.pause").tap()
        XCTAssertTrue(button("pause.moves").waitForExistence(timeout: 5))
        button("pause.moves").tap()
        XCTAssertTrue(button("moves.close").waitForExistence(timeout: 5))
        button("moves.close").tap()
        XCTAssertTrue(button("pause.resume").waitForExistence(timeout: 5), "from the pause menu the card goes back to it")
        button("pause.restart").tap()
        XCTAssertFalse(button("moves.close").waitForExistence(timeout: 2), "the card is shown by itself only once")
    }

    func testTheMovesOpenedFromThePauseMenuOfAnotherModeGoBackToIt() {
        app.launchArguments = ["-uiTesting", "-showMoves", "-route", "training"]
        app.launch()
        XCTAssertTrue(button("game.pause").waitForExistence(timeout: 10))
        XCTAssertFalse(button("moves.close").exists, "only the adventure opens on the card")
        button("game.pause").tap()
        button("pause.moves").tap()
        XCTAssertTrue(button("moves.close").waitForExistence(timeout: 5))
        button("moves.close").tap()
        XCTAssertTrue(button("pause.resume").waitForExistence(timeout: 5))
    }

    func testCollectionAndRecordsOpenAndClose() {
        app.launch()
        XCTAssertTrue(button("home.collection").waitForExistence(timeout: 10))
        button("home.collection").tap()
        XCTAssertTrue(button("collection.scarf.0").waitForExistence(timeout: 5))
        XCTAssertFalse(button("collection.scarf.1").isSelected, "a locked scarf is not in use")
        button("collection.scarf.1").tap()
        XCTAssertTrue(button("collection.scarf.0").isSelected, "tapping a locked scarf changes nothing")
        button("collection.back").tap()
        XCTAssertTrue(button("home.records").waitForExistence(timeout: 5))
        button("home.records").tap()
        XCTAssertTrue(app.staticTexts["Achievements"].waitForExistence(timeout: 5))
        button("records.back").tap()
        XCTAssertTrue(button("home.play").waitForExistence(timeout: 5))
    }

    func testALockedLevelCannotBeStarted() {
        app.launch()
        XCTAssertTrue(button("home.play").waitForExistence(timeout: 10))
        button("home.play").tap()
        XCTAssertTrue(button("map.level.ridge-2").waitForExistence(timeout: 5))
        XCTAssertFalse(button("map.level.ridge-2").isEnabled, "a locked level cannot be chosen")
        XCTAssertTrue(button("map.level.ridge-2").label.contains("Locked"))
        XCTAssertFalse(button("map.level.tiles-1").isEnabled)
        // The start button still belongs to the first level, which is open.
        XCTAssertTrue(button("map.start").isEnabled)
        XCTAssertEqual(button("map.start").label, "Start")
    }

    func testTheOpeningSceneCanBeSkippedAndIsShownOnce() {
        app.launchArguments.append("-showStory")
        app.launch()
        XCTAssertTrue(button("home.play").waitForExistence(timeout: 10))
        button("home.play").tap()
        XCTAssertTrue(button("map.start").waitForExistence(timeout: 5))
        button("map.start").tap()
        XCTAssertTrue(button("story.skip").waitForExistence(timeout: 5))
        button("story.skip").tap()
        XCTAssertTrue(button("game.pause").waitForExistence(timeout: 8))
        button("game.pause").tap()
        button("pause.exit").tap()
        XCTAssertTrue(button("map.start").waitForExistence(timeout: 5))
        button("map.start").tap()
        XCTAssertTrue(button("game.pause").waitForExistence(timeout: 8), "the scene is not told a second time")
    }

    func testTheOpeningSceneEndsByItself() {
        app.launchArguments.append("-showStory")
        app.launch()
        XCTAssertTrue(button("home.play").waitForExistence(timeout: 10))
        button("home.play").tap()
        XCTAssertTrue(button("map.start").waitForExistence(timeout: 5))
        button("map.start").tap()
        XCTAssertTrue(button("story.skip").waitForExistence(timeout: 5))
        let began = Date()
        XCTAssertTrue(button("game.pause").waitForExistence(timeout: 30))
        XCTAssertLessThan(Date().timeIntervalSince(began), 14, "the scene lasts about eight seconds")
    }

    func testTurningTheDeviceKeepsTheGameOnScreen() {
        startFirstLevel()
        XCUIDevice.shared.orientation = .landscapeRight
        XCTAssertTrue(button("game.pause").waitForExistence(timeout: 5))
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(button("game.pause").waitForExistence(timeout: 5))
        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(button("game.pause").waitForExistence(timeout: 5), "the game stays in landscape")
        button("game.pause").tap()
        XCTAssertTrue(button("pause.resume").waitForExistence(timeout: 3))
    }
}
