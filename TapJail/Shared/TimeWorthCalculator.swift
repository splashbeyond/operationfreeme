import Foundation

/// Turns the user's own onboarding answers into a yearly cost of phone time.
/// No assumed values: every number comes from what the user entered.
enum TimeWorthCalculator {
    static let presetHourlyRates: [Double] = [15, 25, 50, 100]

    static func isValidHourlyRate(_ rate: Double) -> Bool {
        rate.isFinite && rate > 0
    }

    /// `dailyHours × 365 × hourlyRate`, or nil when either input is not a positive number.
    static func yearlyCost(dailyHours: Double, hourlyRate: Double) -> Double? {
        guard dailyHours.isFinite, dailyHours > 0, isValidHourlyRate(hourlyRate) else {
            return nil
        }
        return dailyHours * 365 * hourlyRate
    }

    /// Parses a custom hourly value typed with a decimal pad.
    /// Accepts the locale's decimal separator and grouping separator. Rejects 0, negatives and text.
    static func parseHourlyRate(_ text: String, locale: Locale = .current) -> Double? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .decimal

        let value: Double?
        if let number = formatter.number(from: trimmed) {
            value = number.doubleValue
        } else {
            value = Double(trimmed.replacingOccurrences(of: ",", with: "."))
        }

        guard let value, isValidHourlyRate(value) else { return nil }
        return value
    }
}
