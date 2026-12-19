import Foundation

/// Date math for the free-trial timeline on the paywall. Pure, so it can be tested without StoreKit.
struct TrialTimeline: Equatable {
    /// Days before the trial ends that the reminder is sent.
    static let reminderLeadDays = 2

    let start: Date
    let trialDays: Int
    /// Nil when the trial is too short to fit a reminder before it ends.
    let reminderDate: Date?
    let billingDate: Date

    var reminderDay: Int? {
        reminderDate == nil ? nil : trialDays - Self.reminderLeadDays
    }

    /// Builds the timeline for a trial measured in days or weeks. Months and years return nil,
    /// so the paywall hides the timeline rather than guess calendar lengths.
    init?(
        today: Date,
        periodValue: Int,
        periodUnit: IntroOfferPeriodUnit,
        numberOfPeriods: Int,
        calendar: Calendar = .current
    ) {
        guard let days = Self.trialLengthInDays(
            periodValue: periodValue,
            periodUnit: periodUnit,
            numberOfPeriods: numberOfPeriods
        ),
        let billing = calendar.date(byAdding: .day, value: days, to: today) else {
            return nil
        }

        start = today
        trialDays = days
        billingDate = billing

        let reminderOffset = days - Self.reminderLeadDays
        reminderDate = reminderOffset > 0
            ? calendar.date(byAdding: .day, value: reminderOffset, to: today)
            : nil
    }

    static func trialLengthInDays(
        periodValue: Int,
        periodUnit: IntroOfferPeriodUnit,
        numberOfPeriods: Int
    ) -> Int? {
        let total = max(periodValue, 1) * max(numberOfPeriods, 1)
        switch periodUnit {
        case .day:
            return total
        case .week:
            return total * 7
        case .month, .year:
            return nil
        }
    }
}

/// When to send the trial-ending reminder, derived from the real entitlement expiration
/// so it stays correct in Sandbox, where subscription periods are accelerated.
enum TrialReminderTiming: Equatable {
    /// The normal case: `reminderLeadDays` before the trial ends.
    case standard(Date)
    /// The standard time already passed (accelerated Sandbox): halfway between now and expiration.
    case fallback(Date)

    static let minimumRemaining: TimeInterval = 60

    var date: Date {
        switch self {
        case .standard(let date), .fallback(let date):
            return date
        }
    }

    /// Nil means skip: the trial ends in under a minute, or already ended.
    static func compute(expiration: Date, now: Date, calendar: Calendar = .current) -> TrialReminderTiming? {
        let remaining = expiration.timeIntervalSince(now)
        guard remaining >= minimumRemaining else { return nil }

        if let standard = calendar.date(
            byAdding: .day,
            value: -TrialTimeline.reminderLeadDays,
            to: expiration
        ), standard > now {
            return .standard(standard)
        }

        return .fallback(now.addingTimeInterval(remaining / 2))
    }
}
