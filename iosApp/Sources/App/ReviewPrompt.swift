import SwiftUI

/// Decides when to ask for an App Store rating: after a finished Rosary or a reading streak, at most once per app version.
enum ReviewPrompt {
    /// The app version the rating was last requested in.
    static let versionKey = "catecismo.reviewPromptVersion"
    /// Set by the UI tests with a launch argument, so the system prompt never covers a test run.
    static let disabledKey = "catecismo.disableReviewPrompt"
    static let streakDays = 7

    static var currentVersion: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? ""
    }

    static func shouldAsk(lastVersion: String, currentVersion: String, disabled: Bool) -> Bool {
        !disabled && !currentVersion.isEmpty && lastVersion != currentVersion
    }

    /// Calls `request` (the view's `requestReview` action) when allowed, and records the version it was asked in.
    static func requestIfAppropriate(lastVersion: Binding<String>, request: () -> Void) {
        let current = currentVersion
        let disabled = UserDefaults.standard.bool(forKey: disabledKey)
        guard shouldAsk(lastVersion: lastVersion.wrappedValue, currentVersion: current, disabled: disabled) else { return }
        lastVersion.wrappedValue = current
        request()
    }
}
