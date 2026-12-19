import StoreKit
import UIKit

/// Asks for an App Store rating once per app version, after the user gets real value:
/// the first successful lock setup or the first completed breakout, whichever comes first.
/// Never gated on sentiment and never preceded by a custom rating UI.
@MainActor
enum ReviewPrompter {
    private static let delay: Duration = .seconds(2)

    static func requestAfterMilestone() {
        guard let defaults = UserDefaults(suiteName: TapJailConstants.appGroupID) else { return }

        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "unknown"
        let key = TapJailConstants.StorageKey.reviewRequestedForVersion
        guard defaults.string(forKey: key) != version else { return }

        // Recorded before the delay so two milestones in quick succession ask only once.
        defaults.set(version, forKey: key)

        Task { @MainActor in
            try? await Task.sleep(for: delay)
            guard let scene = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .first(where: { $0.activationState == .foregroundActive }) else {
                return
            }
            AppStore.requestReview(in: scene)
        }
    }
}
