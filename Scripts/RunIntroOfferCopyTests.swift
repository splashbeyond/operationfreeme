import Foundation

@main
enum RunIntroOfferCopyTests {
    static func main() {
        var failures: [String] = []

        let weekTrial = IntroOfferTerms(
            paymentMode: .freeTrial,
            localizedPriceString: "$0.00",
            periodValue: 1,
            periodUnit: .week,
            numberOfPeriods: 1
        )
        check(weekTrial.offerSummary() == "Free for 1 week", "one-week trial", failures: &failures)
        check(weekTrial.buttonTitle() == "Start Free Trial", "trial button", failures: &failures)

        let sevenDayTrial = IntroOfferTerms(
            paymentMode: .freeTrial,
            localizedPriceString: "0,00 €",
            periodValue: 7,
            periodUnit: .day,
            numberOfPeriods: 1
        )
        check(sevenDayTrial.offerSummary() == "Free for 7 days", "seven-day trial", failures: &failures)

        let paidUpFront = IntroOfferTerms(
            paymentMode: .payUpFront,
            localizedPriceString: "¥300",
            periodValue: 3,
            periodUnit: .month,
            numberOfPeriods: 1
        )
        check(paidUpFront.offerSummary() == "¥300 for 3 months", "pay up front uses StoreKit price", failures: &failures)
        check(paidUpFront.buttonTitle() == "Start for ¥300", "pay up front button", failures: &failures)

        let payAsYouGo = IntroOfferTerms(
            paymentMode: .payAsYouGo,
            localizedPriceString: "£1.99",
            periodValue: 1,
            periodUnit: .month,
            numberOfPeriods: 3
        )
        check(
            payAsYouGo.offerSummary() == "£1.99 per month for 3 months",
            "pay as you go repeats the StoreKit price",
            failures: &failures
        )

        let longPeriods = IntroOfferTerms(
            paymentMode: .payAsYouGo,
            localizedPriceString: "$0.99",
            periodValue: 2,
            periodUnit: .week,
            numberOfPeriods: 2
        )
        check(
            longPeriods.offerSummary() == "$0.99 every 2 weeks for 4 weeks",
            "multi-unit pay as you go",
            failures: &failures
        )

        let disclosure = weekTrial.renewalDisclosure(regularPrice: "CA$49.99", billingUnit: "per year")
        check(disclosure.contains("Free for 1 week"), "disclosure names the trial", failures: &failures)
        check(disclosure.contains("CA$49.99 per year"), "disclosure uses the live renewal price", failures: &failures)
        check(!disclosure.contains("$9.99"), "disclosure does not invent a monthly price", failures: &failures)
        check(!disclosure.contains("58%"), "disclosure does not invent a savings percent", failures: &failures)

        guard failures.isEmpty else {
            for failure in failures {
                FileHandle.standardError.write(Data("FAIL: \(failure)\n".utf8))
            }
            exit(1)
        }

        print("PASS: introductory-offer copy uses StoreKit periods and localized prices")
    }

    private static func check(
        _ condition: @autoclosure () -> Bool,
        _ message: String,
        failures: inout [String]
    ) {
        if !condition() {
            failures.append(message)
        }
    }
}
