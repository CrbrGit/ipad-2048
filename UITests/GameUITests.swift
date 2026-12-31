import XCTest

final class GameUITests: Driver {
    private func cells(_ app: XCUIApplication) -> String { element(app, "board").value as? String ?? "" }

    func testSwipingUndoingAndComingBack() throws {
        let app = try launch()
        sleep(1)
        keep("play")
        tap(app, "size-4")
        XCTAssert(element(app, "board").waitForExistence(timeout: 15))
        let start = cells(app)
        XCTAssertEqual(start.split(separator: " ").count { $0 != "0" }, 2)
        for _ in 0..<5 { app.swipeLeft(); app.swipeDown(); app.swipeRight(); app.swipeDown() }
        sleep(1)
        let before = cells(app)
        XCTAssertNotEqual(start, before)
        keep("game")
        tap(app, "undo")
        let undone = cells(app)
        XCTAssertNotEqual(undone, before)
        app.terminate()
        app.launchArguments.append("-keeps-data")
        app.launch()
        tap(app, "size-4")
        wait("the same tiles are there") { self.cells(app) == undone }
        tap(app, "options")
        tap(app, "table-navy")
        tap(app, "new-game")
        tap(app, "give-up")
        wait("a new game") { self.cells(app).split(separator: " ").count { $0 != "0" } == 2 }
        tap(app, "back")
        XCTAssert(element(app, "size-3").waitForExistence(timeout: 10))
    }

    func testReachingTheGoalAndGoingOn() throws {
        let app = try launch("won")
        tap(app, "size-3")
        XCTAssert(element(app, "board").waitForExistence(timeout: 15))
        app.swipeRight()
        XCTAssert(element(app, "finish-message").waitForExistence(timeout: 15))
        keep("won")
        keepShow("won-show")
        tap(app, "keep-going")
        let before = cells(app)
        app.swipeLeft(); app.swipeDown(); app.swipeUp()
        XCTAssertNotEqual(cells(app), before)
        XCTAssertFalse(element(app, "finish-message").exists)
    }

    func testTheEnd() throws {
        let app = try launch("lost")
        tap(app, "size-3")
        XCTAssert(element(app, "board").waitForExistence(timeout: 15))
        app.swipeDown()
        XCTAssert(app.alerts.firstMatch.waitForExistence(timeout: 10))
        keep("lost")
        tap(app.alerts.buttons["Undo"])
        sleep(1)
        app.swipeDown()
        tap(app.alerts.buttons["New Game"])
        wait("a new game") { self.cells(app).split(separator: " ").count { $0 != "0" } == 2 }
        tap(app, "back")
        tap(app.buttons["Results"].firstMatch)
        XCTAssert(element(app, "result-77777777-2222-4333-8444-555555555555").waitForExistence(timeout: 10))
    }

    func testFrenchUpright() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = try launch("saved", language: "fr")
        XCTAssert(app.staticTexts["Atteindre 2\u{202F}048"].waitForExistence(timeout: 15) || app.buttons["size-5"].exists)
        sleep(1)
        keep("play-fr-upright")
        tap(app, "size-5")
        for _ in 0..<4 { app.swipeLeft(); app.swipeDown() }
        keep("game-fr-upright")
        tap(app, "back")
        pages(app, "Résultats", "Réglages", shot: "fr")
    }
}
