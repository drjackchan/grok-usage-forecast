import Foundation

// User rule: pure display copy stays out of the view. Files stay under 300 lines.
public struct WelcomeBullet: Equatable, Sendable {
    public let symbol: String
    public let text: String

    public init(symbol: String, text: String) {
        self.symbol = symbol
        self.text = text
    }
}

/// Signed-out welcome card and the first-snapshot status line.
public enum WelcomeCopy {
    public static let title = "Track your Grok usage"
    public static let subtitle = "See weekly burn pace and run-out time right from your menu bar."
    public static let signInTitle = "Sign In to Grok"
    public static let syncingUsage = "Syncing usage..."
    public static let signInFailedTitle = "Sign-in did not finish"
    public static let signInFailedDetail = "Device verification stayed on Completing sign-in. Try again."
    public static let signInRetry = "Try again"

    public static func signInFailureDetail(outcome: String, httpStatus: Int?, path: String) -> String {
        let lowered = outcome.lowercased()
        if lowered.contains("completing sign-in") || lowered == "sign-in did not finish" {
            return signInFailedDetail
        }
        if let httpStatus, httpStatus >= 400 {
            if path.isEmpty {
                return "The site returned HTTP \(httpStatus)."
            }
            return "The site returned HTTP \(httpStatus) for \(path)."
        }
        if lowered.contains("navigation error") {
            if path.isEmpty {
                return outcome
            }
            return "\(outcome) on \(path)."
        }
        if !outcome.isEmpty {
            if path.isEmpty {
                return outcome
            }
            return "\(outcome) on \(path)."
        }
        return "Sign-in failed."
    }

    public static let bullets: [WelcomeBullet] = [
        WelcomeBullet(symbol: "lock.shield", text: "100% on-device (no servers, no telemetry)"),
        WelcomeBullet(symbol: "hand.raised", text: "Zero Keychain prompts or Full Disk Access"),
        WelcomeBullet(
            symbol: "person.crop.circle.badge.checkmark",
            text: "Isolated local sign-in session"
        )
    ]
}
