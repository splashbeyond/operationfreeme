import Foundation

/// Persists the onboarding time-worth answers in the shared App Group defaults.
enum TimeWorthStore {
    struct Answers: Equatable {
        var dailyHours: Double
        var hourlyRate: Double

        var yearlyCost: Double? {
            TimeWorthCalculator.yearlyCost(dailyHours: dailyHours, hourlyRate: hourlyRate)
        }
    }

    private static var defaults: UserDefaults? {
        UserDefaults(suiteName: TapJailConstants.appGroupID)
    }

    static func save(dailyHours: Double, hourlyRate: Double) {
        guard let defaults else { return }
        defaults.set(dailyHours, forKey: TapJailConstants.StorageKey.onboardingDailyPhoneHours)
        defaults.set(hourlyRate, forKey: TapJailConstants.StorageKey.onboardingHourlyTimeValue)
        if let cost = TimeWorthCalculator.yearlyCost(dailyHours: dailyHours, hourlyRate: hourlyRate) {
            defaults.set(cost, forKey: TapJailConstants.StorageKey.onboardingYearlyTimeCost)
        }
    }

    /// Returns saved answers only when both are present and positive.
    static func load() -> Answers? {
        guard let defaults else { return nil }
        let hours = defaults.double(forKey: TapJailConstants.StorageKey.onboardingDailyPhoneHours)
        let rate = defaults.double(forKey: TapJailConstants.StorageKey.onboardingHourlyTimeValue)
        let answers = Answers(dailyHours: hours, hourlyRate: rate)
        return answers.yearlyCost == nil ? nil : answers
    }
}
