import XCTest

final class FlowUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        executionTimeAllowance = 900
    }

    private func launch(_ options: [String], language: String = "en") {
        app = XCUIApplication()
        let locale = ["en": "en_US", "zh-Hans": "zh_CN", "zh-Hant": "zh_TW", "ja": "ja_JP"][language] ?? "en_US"
        app.launchArguments = ["-ui-test", "-reset", "-AppleLanguages", "(\(language))", "-AppleLocale", locale] + options
        app.launch()
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func tap(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let target = element(id)
        XCTAssertTrue(target.waitForExistence(timeout: 8), id, file: file, line: line)
        let until = Date().addingTimeInterval(5)
        while !target.isHittable && Date() < until { RunLoop.current.run(until: Date().addingTimeInterval(0.2)) }
        target.tap()
    }

    private var rows: Int { app.descendants(matching: .any).matching(identifier: "kind.row").count }

    private func shot(_ name: String) {
        RunLoop.current.run(until: Date().addingTimeInterval(1.2))
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }


    func testTemplateOneTapThenFreeLimitPaywall() {
        launch([])
        tap("template.a")
        XCTAssertTrue(element("hero.kinds").waitForExistence(timeout: 6))
        XCTAssertEqual(rows, 3)
        tap("home.add")
        XCTAssertTrue(element("paywall.buy").waitForExistence(timeout: 6))
    }

    func testImportFromCityText() {
        launch(["-open-import", "-import-sample"])
        XCTAssertTrue(element("import.result").waitForExistence(timeout: 8))
        tap("import.add")
        XCTAssertTrue(element("hero.kinds").waitForExistence(timeout: 6))
        XCTAssertEqual(rows, 3, "free version keeps 3 kinds")
        XCTAssertTrue(element("paywall.buy").waitForExistence(timeout: 6))
    }

    func testAddKindWithEditorAsPro() {
        launch(["-seed", "-pro"])
        XCTAssertTrue(element("hero.kinds").waitForExistence(timeout: 10))
        let before = rows
        tap("home.add")
        tap("art.can")
        tap("day.6")
        XCTAssertTrue(element("editor.preview").waitForExistence(timeout: 5))
        tap("editor.save")
        let until = Date().addingTimeInterval(5)
        while rows == before && Date() < until { RunLoop.current.run(until: Date().addingTimeInterval(0.2)) }
        XCTAssertEqual(rows, before + 1)
    }

    func testFirstOpenPaywallCanBeClosed() {
        launch(["-first-paywall"])
        XCTAssertTrue(element("paywall.title").waitForExistence(timeout: 8))
        shot("paid-01-paywall")
        tap("paywall.close")
        XCTAssertTrue(element("template.a").waitForExistence(timeout: 6))
    }

    func testCalendarIsOneFreeTry() {
        launch(["-seed"])
        XCTAssertTrue(element("hero.kinds").waitForExistence(timeout: 10))
        tap("home.calendar")
        XCTAssertTrue(element("calendar.grid").waitForExistence(timeout: 6))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        tap("home.calendar")
        XCTAssertTrue(element("paywall.buy").waitForExistence(timeout: 6))
    }

    func testStoreShots() {
        for language in ["en", "zh-Hans", "zh-Hant", "ja"] {
            launch(["-seed", "-pro"], language: language)
            XCTAssertTrue(element("hero.kinds").waitForExistence(timeout: 10))
            shot("store-\(language)-01-home")

            launch(["-seed", "-pro", "-open-calendar"], language: language)
            XCTAssertTrue(element("calendar.grid").waitForExistence(timeout: 10))
            shot("store-\(language)-02-calendar")

            launch(["-seed", "-pro", "-open-editor"], language: language)
            XCTAssertTrue(element("editor.preview").waitForExistence(timeout: 10))
            shot("store-\(language)-03-editor")

            launch(["-pro", "-open-import", "-import-sample"], language: language)
            XCTAssertTrue(element("import.result").waitForExistence(timeout: 10))
            shot("store-\(language)-04-import")

            launch(["-seed", "-pro", "-open-share"], language: language)
            XCTAssertTrue(element("share.preview").waitForExistence(timeout: 10))
            shot("store-\(language)-05-share")

            launch(["-seed", "-pro", "-search-sample"], language: language)
            XCTAssertTrue(element("search.row").waitForExistence(timeout: 10))
            shot("store-\(language)-06-search")
        }
    }
}
