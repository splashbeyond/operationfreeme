import Foundation

/// Standalone tests for the pricing update. Run with Scripts/run-tests.sh.
@main
enum RunPricingTests {
    static var failures: [String] = []

    static func main() {
        timeWorthMath()
        hourlyRateParsing()
        trialTimelineDates()
        reminderTiming()

        guard failures.isEmpty else {
            for failure in failures {
                FileHandle.standardError.write(Data("FAIL: \(failure)\n".utf8))
            }
            exit(1)
        }
        print("PASS: time-worth math, trial timeline and reminder timing")
    }

    // MARK: - Time worth

    static func timeWorthMath() {
        check(TimeWorthCalculator.yearlyCost(dailyHours: 4, hourlyRate: 25) == 36_500, "4h x 365 x 25")
        check(TimeWorthCalculator.yearlyCost(dailyHours: 3, hourlyRate: 15) == 16_425, "3h x 365 x 15")
        check(TimeWorthCalculator.yearlyCost(dailyHours: 2.5, hourlyRate: 32.5) == 2.5 * 365 * 32.5, "fractional inputs")
        check(TimeWorthCalculator.yearlyCost(dailyHours: 4, hourlyRate: 0) == nil, "zero rate rejected")
        check(TimeWorthCalculator.yearlyCost(dailyHours: 4, hourlyRate: -10) == nil, "negative rate rejected")
        check(TimeWorthCalculator.yearlyCost(dailyHours: 4, hourlyRate: .nan) == nil, "NaN rate rejected")
        check(TimeWorthCalculator.yearlyCost(dailyHours: 0, hourlyRate: 25) == nil, "zero hours rejected")
        check(TimeWorthCalculator.presetHourlyRates == [15, 25, 50, 100], "preset values")
    }

    static func hourlyRateParsing() {
        let us = Locale(identifier: "en_US")
        let de = Locale(identifier: "de_DE")
        check(TimeWorthCalculator.parseHourlyRate("32.5", locale: us) == 32.5, "US decimal")
        check(TimeWorthCalculator.parseHourlyRate("32,5", locale: de) == 32.5, "German decimal comma")
        check(TimeWorthCalculator.parseHourlyRate(" 40 ", locale: us) == 40, "trims whitespace")
        check(TimeWorthCalculator.parseHourlyRate("0", locale: us) == nil, "zero rejected")
        check(TimeWorthCalculator.parseHourlyRate("0.00", locale: us) == nil, "zero decimal rejected")
        check(TimeWorthCalculator.parseHourlyRate("-5", locale: us) == nil, "negative rejected")
        check(TimeWorthCalculator.parseHourlyRate("abc", locale: us) == nil, "text rejected")
        check(TimeWorthCalculator.parseHourlyRate("", locale: us) == nil, "empty rejected")
    }

    // MARK: - Trial timeline

    static func trialTimelineDates() {
        let calendar = utcCalendar
        let today = date(2026, 12, 19, calendar)

        guard let sevenDays = TrialTimeline(
            today: today, periodValue: 7, periodUnit: .day, numberOfPeriods: 1, calendar: calendar
        ) else {
            return check(false, "7-day trial builds a timeline")
        }
        check(sevenDays.trialDays == 7, "7-day trial length")
        check(sevenDays.reminderDay == 5, "reminder on day 5")
        check(sevenDays.reminderDate == date(2026, 12, 24, calendar), "reminder date is today + 5")
        check(sevenDays.billingDate == date(2026, 12, 26, calendar), "billing date is today + 7")

        let oneWeek = TrialTimeline(
            today: today, periodValue: 1, periodUnit: .week, numberOfPeriods: 1, calendar: calendar
        )
        check(oneWeek == sevenDays, "1-week period equals 7 days")

        let twoWeeks = TrialTimeline(
            today: today, periodValue: 1, periodUnit: .week, numberOfPeriods: 2, calendar: calendar
        )
        check(twoWeeks?.trialDays == 14 && twoWeeks?.reminderDay == 12, "2 x 1 week = 14 days, reminder day 12")

        let crossesYear = TrialTimeline(
            today: date(2026, 12, 29, calendar), periodValue: 7, periodUnit: .day, numberOfPeriods: 1, calendar: calendar
        )
        check(crossesYear?.billingDate == date(2027, 1, 5, calendar), "billing date crosses the year")

        let twoDays = TrialTimeline(
            today: today, periodValue: 2, periodUnit: .day, numberOfPeriods: 1, calendar: calendar
        )
        check(twoDays != nil && twoDays?.reminderDate == nil, "2-day trial has no reminder step")

        check(
            TrialTimeline(today: today, periodValue: 1, periodUnit: .month, numberOfPeriods: 1, calendar: calendar) == nil,
            "month trial hides timeline"
        )
        check(
            TrialTimeline(today: today, periodValue: 1, periodUnit: .year, numberOfPeriods: 1, calendar: calendar) == nil,
            "year trial hides timeline"
        )
    }

    // MARK: - Reminder timing

    static func reminderTiming() {
        let calendar = utcCalendar
        let now = date(2026, 12, 19, calendar)
        let expiration = date(2026, 12, 26, calendar)

        check(
            TrialReminderTiming.compute(expiration: expiration, now: now, calendar: calendar)
                == .standard(date(2026, 12, 24, calendar)),
            "reminder is expiration - 2 days"
        )

        // Accelerated Sandbox: a 7-day trial lasts minutes.
        let sandboxExpiration = now.addingTimeInterval(180)
        check(
            TrialReminderTiming.compute(expiration: sandboxExpiration, now: now, calendar: calendar)
                == .fallback(now.addingTimeInterval(90)),
            "past reminder falls back to halfway"
        )

        check(
            TrialReminderTiming.compute(expiration: now.addingTimeInterval(30), now: now, calendar: calendar) == nil,
            "under 60 seconds left skips"
        )
        check(
            TrialReminderTiming.compute(expiration: now.addingTimeInterval(-60), now: now, calendar: calendar) == nil,
            "already expired skips"
        )
    }

    // MARK: - Helpers

    static var utcCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    static func date(_ year: Int, _ month: Int, _ day: Int, _ calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 10))!
    }

    static func check(_ condition: @autoclosure () -> Bool, _ message: String) {
        if !condition() {
            failures.append(message)
        }
    }
}
