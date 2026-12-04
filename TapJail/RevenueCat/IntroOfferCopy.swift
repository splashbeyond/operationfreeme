import Foundation

/// How an App Store introductory offer charges the customer.
/// Prices stay in the localized string StoreKit already formatted.
enum IntroOfferPaymentMode: Equatable {
    case freeTrial
    case payUpFront
    case payAsYouGo
}

enum IntroOfferPeriodUnit: Equatable {
    case day
    case week
    case month
    case year
}

/// Introductory-offer terms taken from StoreKit. This type does not contain prices of its own.
struct IntroOfferTerms: Equatable {
    var paymentMode: IntroOfferPaymentMode
    var localizedPriceString: String
    var periodValue: Int
    var periodUnit: IntroOfferPeriodUnit
    var numberOfPeriods: Int

    var periodCount: Int {
        max(periodValue, 1)
    }

    var periodRepetitions: Int {
        max(numberOfPeriods, 1)
    }

    var totalPeriodCount: Int {
        periodCount * periodRepetitions
    }

    func offerSummary() -> String {
        let total = Self.phrase(value: totalPeriodCount, unit: periodUnit)

        switch paymentMode {
        case .freeTrial:
            return "Free for \(total)"
        case .payUpFront:
            return "\(localizedPriceString) for \(total)"
        case .payAsYouGo:
            if periodRepetitions == 1 {
                return "\(localizedPriceString) for \(Self.phrase(value: periodCount, unit: periodUnit))"
            }
            if periodCount == 1 {
                return "\(localizedPriceString) per \(Self.singular(periodUnit)) for \(total)"
            }
            let each = Self.phrase(value: periodCount, unit: periodUnit)
            return "\(localizedPriceString) every \(each) for \(total)"
        }
    }

    func buttonTitle() -> String {
        switch paymentMode {
        case .freeTrial:
            return "Start Free Trial"
        case .payUpFront, .payAsYouGo:
            return "Start for \(localizedPriceString)"
        }
    }

    func renewalDisclosure(regularPrice: String, billingUnit: String) -> String {
        let summary = offerSummary()
        let renewal = "the subscription renews for \(regularPrice) \(billingUnit) unless canceled at least 24 hours before the current period ends. Manage or cancel in your App Store account settings."

        switch paymentMode {
        case .freeTrial:
            return "\(summary). After the trial, \(regularPrice) \(billingUnit) is charged to your Apple ID unless you cancel at least 24 hours before the trial ends. Then \(renewal)"
        case .payUpFront, .payAsYouGo:
            return "\(summary). After the introductory offer, \(renewal) Payment is charged to your Apple ID."
        }
    }

    static func phrase(value: Int, unit: IntroOfferPeriodUnit) -> String {
        let count = max(value, 1)
        let noun = count == 1 ? singular(unit) : plural(unit)
        return "\(count) \(noun)"
    }

    static func singular(_ unit: IntroOfferPeriodUnit) -> String {
        switch unit {
        case .day: return "day"
        case .week: return "week"
        case .month: return "month"
        case .year: return "year"
        }
    }

    static func plural(_ unit: IntroOfferPeriodUnit) -> String {
        switch unit {
        case .day: return "days"
        case .week: return "weeks"
        case .month: return "months"
        case .year: return "years"
        }
    }
}
