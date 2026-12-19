import DeviceActivity
import Foundation

enum TapJailConstants {
    static let appGroupID = "group.com.piperstudio.tapjail"
    static let urlScheme = "tapjail"
    static let prisonURL = URL(string: "tapjail://prison")!

    enum DeviceActivity {
        static let dailyBudget = DeviceActivityName("tapjail.daily-budget")
        static let activeSessionBudget = DeviceActivityName("tapjail.active-session-budget")
        static let extensionBudget = DeviceActivityName("tapjail.extension-budget")
        static let dailyTracking = DeviceActivityName("tapjail.daily-tracking")
        static let extensionMinutes = BudgetPolicy.extensionMinutes
        static let minimumBudgetMinutes = BudgetPolicy.minimumMinutes
        static let maximumBudgetMinutes = BudgetPolicy.maximumMinutes
        static let budgetStepMinutes = BudgetPolicy.stepMinutes

        static var supportedBudgetMinutes: [Int] {
            BudgetPolicy.supportedMinutes
        }

        static func normalizedBudgetMinutes(_ minutes: Int) -> Int {
            BudgetPolicy.normalizedMinutes(minutes)
        }

        static func event(for stage: Int) -> DeviceActivityEvent.Name {
            DeviceActivityEvent.Name("tapjail.breakout-stage-\(stage)")
        }

        static func stage(for event: DeviceActivityEvent.Name) -> Int? {
            let prefix = "tapjail.breakout-stage-"
            guard event.rawValue.hasPrefix(prefix) else { return nil }
            return Int(event.rawValue.dropFirst(prefix.count))
        }

        static func tapsRequired(for stage: Int) -> Int {
            BudgetPolicy.tapsRequired(for: stage)
        }
    }

    enum StorageKey {
        static let selectedActivitySelection = "selectedActivitySelection"
        static let isLockActive = "isLockActive"
        static let tapTarget = "tapTarget"
        static let sessionStartedAt = "sessionStartedAt"
        static let dailyBudgetMinutes = "dailyBudgetMinutes"
        static let activeBudgetMinutes = "activeBudgetMinutes"
        static let budgetStartedAt = "budgetStartedAt"
        static let isBudgetMonitoring = "isBudgetMonitoring"
        static let budgetDayIdentifier = "budgetDayIdentifier"
        static let budgetThresholdReached = "budgetThresholdReached"
        static let budgetThresholdReachedAt = "budgetThresholdReachedAt"
        static let breakoutStage = "breakoutStage"
        static let extensionMinutes = "extensionMinutes"
        static let isExtensionActive = "isExtensionActive"
        static let budgetCommittedAt = "budgetCommittedAt"
        static let correctionUsedDayIdentifier = "correctionUsedDayIdentifier"
        static let bonusBudgetChangeAvailable = "bonusBudgetChangeAvailable"
        static let budgetChangeUsedDayIdentifier = "budgetChangeUsedDayIdentifier"
        static let pendingBudgetMinutes = "pendingBudgetMinutes"
        static let pendingActivitySelection = "pendingActivitySelection"
        static let hasSeenOnboarding = "hasSeenOnboarding"
        static let onboardingCompletedAt = "onboardingCompletedAt"
        static let hasSeenSetupGuide = "hasSeenSetupGuide"
        static let emotionalLevel = "emotionalLevel"
        static let prisonMessageRotation = "prisonMessageRotation"
        static let onboardingDailyPhoneHours = "onboardingDailyPhoneHours"
        static let onboardingHourlyTimeValue = "onboardingHourlyTimeValue"
        static let onboardingYearlyTimeCost = "onboardingYearlyTimeCost"
        static let reviewRequestedForVersion = "reviewRequestedForVersion"
    }

    enum NotificationID {
        static let trialEndingReminder = "tapjail.trial-ending-reminder"
    }

    enum RevenueCat {
        // Public RevenueCat SDK key for the TapJail app.
        static let apiKey = "appl_ZBWIGTDEzMQSByksQhujBNldruS"
        static let proEntitlement = "TapJail Pro"

        enum ProductID {
            static let weekly   = "weekly"
            static let monthly  = "monthly"
            static let yearly   = "yearly"
            static let lifetime = "lifetime"
        }
    }

    enum Legal {
        static let privacyPolicyURL = URL(
            string: "https://tapjail.vercel.app/privacy.html"
        )!
        static let termsOfUseURL = URL(
            string: "https://tapjail.vercel.app/terms.html"
        )!
    }

    static func localDayIdentifier(for date: Date = Date()) -> String {
        let components = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return "\(components.year ?? 0)-\(components.month ?? 0)-\(components.day ?? 0)"
    }

    enum SharedFile {
        static let shieldState = "TapJailShieldState.plist"

        static func readTapTarget() -> Int {
            guard let url = url(for: shieldState),
                  let data = try? Data(contentsOf: url),
                  let state = try? PropertyListSerialization.propertyList(
                    from: data,
                    options: [],
                    format: nil
                  ) as? [String: Any],
                  let tapTarget = state["tapTarget"] as? Int,
                  tapTarget > 0 else {
                return 100
            }

            return tapTarget
        }

        static func writeTapTarget(_ tapTarget: Int) {
            guard let url = url(for: shieldState),
                  let data = try? PropertyListSerialization.data(
                    fromPropertyList: ["tapTarget": tapTarget],
                    format: .binary,
                    options: 0
                  ) else {
                return
            }

            try? data.write(to: url, options: .atomic)
        }

        private static func url(for filename: String) -> URL? {
            FileManager.default
                .containerURL(forSecurityApplicationGroupIdentifier: appGroupID)?
                .appendingPathComponent(filename)
        }
    }
}
