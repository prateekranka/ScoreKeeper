import XCTest

@MainActor
enum UITestLaunch {
    enum Account {
        case unlocked
        case exhausted
        case grandfathered(starts: Int)

        var arguments: [String] {
            switch self {
            case .unlocked: return ["-unlock-pro"]
            case .exhausted: return ["-free-games-exhausted", "-exit-offer-seen"]
            case .grandfathered(let starts): return ["-grandfathered", String(starts), "-exit-offer-seen"]
            }
        }
    }

    static func launch(_ app: XCUIApplication, account: Account, arguments: [String] = []) {
        app.launchArguments = ["-in-memory-store", "-force-light-theme"] + account.arguments + arguments
        app.launch()
    }
}

@MainActor
final class ScoreKeeperUITestsLaunchTests: XCTestCase {

    override class var runsForEachTargetApplicationUIConfiguration: Bool {
        true
    }

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testLaunch() throws {
        let app = XCUIApplication()
        UITestLaunch.launch(app, account: .unlocked)
        XCTAssertTrue(app.buttons["new_game_button"].waitForExistence(timeout: 5))

        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "Launch Screen"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
