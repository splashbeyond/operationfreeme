import Foundation

/// Turns the user's own onboarding answers into a yearly cost of phone time.
/// No assumed values: every number comes from what the user entered.
enum TimeWorthCalculator {
    /// Hourly values the onboarding slider snaps to, $1 to $1,000. Steps widen as values grow,
    /// so low values stay precise and the top of the range is still quick to reach.
    static let sliderValues: [Double] = {
        var values: [Double] = []
        values += stride(from: 1.0, through: 20, by: 1)
        values += stride(from: 25.0, through: 100, by: 5)
        values += stride(from: 110.0, through: 300, by: 10)
        values += stride(from: 325.0, through: 500, by: 25)
        values += stride(from: 550.0, through: 1000, by: 50)
        return values
    }()

    static let defaultSliderIndex: Int = sliderValues.firstIndex(of: 25) ?? 0

    /// The top of the slider reads "$1,000+" and counts as $1,000 in the math.
    static func isTopOfRange(index: Int) -> Bool {
        index >= sliderValues.count - 1
    }

    static func sliderValue(at index: Int) -> Double {
        sliderValues[min(max(index, 0), sliderValues.count - 1)]
    }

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
}
