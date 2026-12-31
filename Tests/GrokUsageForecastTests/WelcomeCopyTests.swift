import XCTest
import GrokUsageForecast

final class WelcomeCopyTests: XCTestCase {
    func testSignedOutWelcomeCopy() {
        XCTAssertEqual(WelcomeCopy.title, "Track your Grok usage")
        XCTAssertEqual(
            WelcomeCopy.subtitle,
            "See weekly burn pace and run-out time right from your menu bar."
        )
        XCTAssertEqual(WelcomeCopy.signInTitle, "Sign In to Grok")
        XCTAssertEqual(WelcomeCopy.syncingUsage, "Syncing usage...")
        XCTAssertEqual(WelcomeCopy.signInFailedTitle, "Sign-in did not finish")
        XCTAssertEqual(
            WelcomeCopy.signInFailedDetail,
            "Device verification stayed on Completing sign-in. Try again."
        )
        XCTAssertEqual(WelcomeCopy.signInRetry, "Try again")
        XCTAssertEqual(
            WelcomeCopy.signInFailureDetail(
                outcome: "HTTP 403",
                httpStatus: 403,
                path: "/dashboard/usage"
            ),
            "The site returned HTTP 403 for /dashboard/usage."
        )
        XCTAssertEqual(
            WelcomeCopy.signInFailureDetail(
                outcome: "Sign-in did not finish",
                httpStatus: 200,
                path: "/oauth-complete"
            ),
            WelcomeCopy.signInFailedDetail
        )
        XCTAssertEqual(
            WelcomeCopy.signInFailureDetail(
                outcome: "Navigation error 102",
                httpStatus: 403,
                path: "/cookie-chain"
            ),
            "The site returned HTTP 403 for /cookie-chain."
        )
        XCTAssertEqual(
            WelcomeCopy.bullets.map(\.symbol),
            ["lock.shield", "hand.raised", "person.crop.circle.badge.checkmark"]
        )
        XCTAssertEqual(
            WelcomeCopy.bullets.map(\.text),
            [
                "100% on-device (no servers, no telemetry)",
                "Zero Keychain prompts or Full Disk Access",
                "Isolated local sign-in session"
            ]
        )
        let copy = [
            WelcomeCopy.title,
            WelcomeCopy.subtitle,
            WelcomeCopy.signInTitle,
            WelcomeCopy.syncingUsage,
            WelcomeCopy.signInFailedTitle,
            WelcomeCopy.signInFailedDetail,
            WelcomeCopy.signInRetry,
            WelcomeCopy.signInFailureDetail(outcome: "HTTP 403", httpStatus: 403, path: "/dashboard/usage")
        ] + WelcomeCopy.bullets.map(\.text)
        assertNoDash(copy.joined(separator: "\n"))
    }

    func testSignedOutMenuBarSymbol() {
        XCTAssertEqual(MenuBarCopy.signedOutSymbol, "gauge.with.dots.needle.33percent")
        XCTAssertFalse(MenuBarCopy.signedOutSymbol.isEmpty)
        assertNoDash(MenuBarCopy.signedOutSymbol)
    }

    private func assertNoDash(_ text: String) {
        XCTAssertFalse(text.contains("—"))
        XCTAssertFalse(text.contains("–"))
    }
}
