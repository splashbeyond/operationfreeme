import RevenueCat
import SwiftUI
import UserNotifications

struct TapJailPaywallView: View {
    @EnvironmentObject private var purchases: PurchaseManager

    var onEntitlementUnlocked: (() -> Void)?

    @State private var selectedPackageIdentifier: String?
    @State private var introEligibility: [String: IntroEligibilityStatus] = [:]
    @State private var timeWorth: TimeWorthStore.Answers? = TimeWorthStore.load()
    @State private var canPromiseReminder = false

    private var packages: [Package] {
        let availablePackages = purchases.offerings?.current?.availablePackages ?? []

        return availablePackages
            .filter { package in
                isYearly(package) || isWeekly(package)
            }
            .sorted { lhs, rhs in
                isYearly(lhs) && !isYearly(rhs)
            }
    }

    private var selectedPackage: Package? {
        packages.first { $0.identifier == selectedPackageIdentifier }
            ?? packages.first
    }

    var body: some View {
        ZStack {
            TapJailColor.black.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 20) {
                    header
                    timeBackCard
                    outcomes
                    commitmentCard

                    if packages.isEmpty {
                        unavailableState
                    } else {
                        if let timeWorth {
                            valueAnchor(for: timeWorth)
                        }

                        packageOptions

                        if let selectedPackage {
                            purchaseSummary(for: selectedPackage)

                            if let timeline = trialTimeline(for: selectedPackage) {
                                trialTimelineView(timeline, package: selectedPackage)
                            }

                            purchaseButton(for: selectedPackage)

                            if let timeline = trialTimeline(for: selectedPackage) {
                                Text("\(timeline.trialDays) days free, then \(selectedPackage.storeProduct.localizedPriceString) \(billingUnit(for: selectedPackage)). Cancel anytime.")
                                    .font(.tapJail(14, weight: .bold))
                                    .foregroundStyle(TapJailColor.white)
                                    .multilineTextAlignment(.center)
                                    .fixedSize(horizontal: false, vertical: true)
                            }

                            renewalDisclosure(for: selectedPackage)
                        }
                    }

                    restoreButton
                    legalLinks
                }
                .frame(maxWidth: 560)
                .padding(.horizontal, 20)
                .padding(.top, 36)
                .padding(.bottom, 28)
                .frame(maxWidth: .infinity)
            }

            if purchases.isLoading {
                TapJailColor.black.opacity(0.55).ignoresSafeArea()
                ProgressView()
                    .controlSize(.large)
                    .tint(TapJailColor.green)
            }
        }
        .task {
            if purchases.offerings == nil {
                await purchases.refresh()
            }
            selectDefaultPackage()
            timeWorth = TimeWorthStore.load()
            await refreshReminderPermission()
            await refreshIntroEligibility()
        }
        .onChange(of: packages.map(\.identifier)) { _, _ in
            selectDefaultPackage()
            Task { await refreshIntroEligibility() }
        }
        .onChange(of: purchases.isPro) { _, isPro in
            if isPro {
                onEntitlementUnlocked?()
            }
        }
        .alert(item: $purchases.purchaseError) { error in
            Alert(
                title: Text("Purchase issue"),
                message: Text(error.message),
                dismissButton: .default(Text("OK"))
            )
        }
    }

    private var header: some View {
        VStack(spacing: 14) {
            Image("TapJailIcon")
                .resizable()
                .scaledToFit()
                .frame(width: 72, height: 72)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            Text("Make a commitment\nto your time.")
                .font(.tapJail(32, weight: .bold))
                .foregroundStyle(TapJailColor.white)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Text("TapJail adds real friction between you and the apps you open without thinking.")
                .font(.tapJail(16))
                .foregroundStyle(TapJailColor.muted)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var timeBackCard: some View {
        VStack(spacing: 10) {
            Text("WHAT ONE LESS HOUR A DAY ADDS UP TO")
                .font(.tapJail(11, weight: .bold))
                .foregroundStyle(TapJailColor.green)
                .tracking(1.1)
                .multilineTextAlignment(.center)

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("365")
                    .font(.tapJail(48, weight: .bold))
                    .foregroundStyle(TapJailColor.white)

                Text("hours a year")
                    .font(.tapJail(18, weight: .bold))
                    .foregroundStyle(TapJailColor.muted)
            }
            .accessibilityElement(children: .combine)

            Text("That is about 15 full days you can spend on the rest of your life.")
                .font(.tapJail(15))
                .foregroundStyle(TapJailColor.white)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Text("Based on reducing screen time by one hour per day. Individual results vary.")
                .font(.tapJail(11))
                .foregroundStyle(TapJailColor.muted.opacity(0.8))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 18)
        .padding(.vertical, 20)
        .background(
            LinearGradient(
                colors: [
                    TapJailColor.green.opacity(0.2),
                    TapJailColor.surface
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(TapJailColor.green.opacity(0.55), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var outcomes: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("WHAT YOU ARE GETTING BACK")
                .font(.tapJail(12, weight: .bold))
                .foregroundStyle(TapJailColor.muted)
                .tracking(1.1)

            outcomeRow(
                icon: "brain.head.profile",
                title: "Your attention",
                detail: "Interrupt automatic app opens before they become another lost hour."
            )

            outcomeRow(
                icon: "person.2.fill",
                title: "More presence",
                detail: "Create space for people, work, rest, and everything beyond the screen."
            )

            outcomeRow(
                icon: "checkmark.circle.fill",
                title: "A choice you control",
                detail: "Use apps when they are worth the taps, not simply because they are there."
            )
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TapJailColor.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(TapJailColor.divider, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func outcomeRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(TapJailColor.green)
                .frame(width: 32, height: 32)
                .background(TapJailColor.green.opacity(0.12))
                .clipShape(Circle())
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.tapJail(16, weight: .bold))
                    .foregroundStyle(TapJailColor.white)

                Text(detail)
                    .font(.tapJail(13))
                    .foregroundStyle(TapJailColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private var commitmentCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "hand.raised.fill")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(TapJailColor.white)
                .frame(width: 36, height: 36)
                .background(TapJailColor.red)
                .clipShape(Circle())
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 5) {
                Text("This is a commitment, not a quick fix.")
                    .font(.tapJail(16, weight: .bold))
                    .foregroundStyle(TapJailColor.white)

                Text("You choose the limit. TapJail holds the line. Breaking out takes deliberate effort, and the tap requirement increases each time.")
                    .font(.tapJail(13))
                    .foregroundStyle(TapJailColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TapJailColor.red.opacity(0.1))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(TapJailColor.red.opacity(0.45), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private var packageOptions: some View {
        VStack(spacing: 12) {
            Text("CHOOSE YOUR COMMITMENT")
                .font(.tapJail(12, weight: .bold))
                .foregroundStyle(TapJailColor.muted)
                .tracking(1.1)
                .frame(maxWidth: .infinity, alignment: .leading)

            ForEach(packages, id: \.identifier) { package in
                let isSelected = package.identifier == selectedPackage?.identifier

                Button {
                    selectedPackageIdentifier = package.identifier
                    UISelectionFeedbackGenerator().selectionChanged()
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(isSelected ? TapJailColor.green : TapJailColor.muted)

                        VStack(alignment: .leading, spacing: 4) {
                            if isYearly(package) {
                                Text("BEST VALUE")
                                    .font(.tapJail(10, weight: .bold))
                                    .foregroundStyle(TapJailColor.black)
                                    .tracking(0.6)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(TapJailColor.green)
                                    .clipShape(Capsule())
                            }

                            Text(planName(for: package))
                                .font(.tapJail(17, weight: .bold))
                                .foregroundStyle(TapJailColor.white)

                            Text(billingDescription(for: package))
                                .font(.tapJail(13))
                                .foregroundStyle(TapJailColor.muted)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Spacer(minLength: 12)

                        VStack(alignment: .trailing, spacing: 2) {
                            Text(package.storeProduct.localizedPriceString)
                                .font(.tapJail(20, weight: .bold))
                                .foregroundStyle(TapJailColor.white)

                            if isYearly(package), let perWeek = weeklyEquivalent(for: package) {
                                Text("\(perWeek)/week")
                                    .font(.tapJail(12))
                                    .foregroundStyle(TapJailColor.muted)
                            }
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity)
                    .background(isSelected ? TapJailColor.green.opacity(0.12) : TapJailColor.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(
                                isSelected ? TapJailColor.green : TapJailColor.divider,
                                lineWidth: isSelected ? 2 : 1
                            )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(
                    "\(planName(for: package)), \(billingDescription(for: package))"
                )
            }
        }
    }

    private func valueAnchor(for answers: TimeWorthStore.Answers) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if let cost = answers.yearlyCost {
                Text("You estimated your phone time is worth about \(Self.wholeCurrency(cost)) a year.")
                    .font(.tapJail(15, weight: .bold))
                    .foregroundStyle(TapJailColor.white)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let yearly = packages.first(where: isYearly), selectedPackage.map(isYearly) == true {
                Text("TapJail Pro Yearly is \(yearly.storeProduct.localizedPriceString) a year.")
                    .font(.tapJail(14))
                    .foregroundStyle(TapJailColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TapJailColor.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(TapJailColor.divider, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    /// Live yearly price / 52, formatted with the product's own currency formatter.
    private func weeklyEquivalent(for package: Package) -> String? {
        let product = package.storeProduct
        guard let formatter = product.priceFormatter?.copy() as? NumberFormatter else { return nil }
        formatter.roundingMode = .halfUp
        let weekly = product.price / 52
        return formatter.string(from: weekly as NSDecimalNumber)
    }

    private static func wholeCurrency(_ value: Double) -> String {
        let code = Locale.current.currency?.identifier ?? "USD"
        return value.formatted(.currency(code: code).precision(.fractionLength(0)))
    }

    private func trialTimeline(for package: Package) -> TrialTimeline? {
        guard isYearly(package),
              let terms = eligibleIntroTerms(for: package),
              terms.paymentMode == .freeTrial else {
            return nil
        }
        return TrialTimeline(
            today: Date(),
            periodValue: terms.periodValue,
            periodUnit: terms.periodUnit,
            numberOfPeriods: terms.numberOfPeriods
        )
    }

    private func trialTimelineView(_ timeline: TrialTimeline, package: Package) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("HOW YOUR TRIAL WORKS")
                .font(.tapJail(12, weight: .bold))
                .foregroundStyle(TapJailColor.muted)
                .tracking(1.1)
                .padding(.bottom, 14)

            timelineStep(
                icon: "lock.open.fill",
                label: "Today, \(Self.shortDate(timeline.start))",
                detail: "Unlock TapJail and set your first daily limit.",
                isLast: false
            )

            if let reminderDate = timeline.reminderDate, let reminderDay = timeline.reminderDay {
                timelineStep(
                    icon: "bell.fill",
                    label: "Day \(reminderDay), \(Self.shortDate(reminderDate))",
                    detail: canPromiseReminder
                        ? "We'll remind you before your trial ends."
                        : "Two days before your trial ends.",
                    isLast: false
                )
            }

            timelineStep(
                icon: "creditcard.fill",
                label: "Day \(timeline.trialDays), \(Self.shortDate(timeline.billingDate))",
                detail: "Your trial ends and you'll be billed \(package.storeProduct.localizedPriceString) \(billingUnit(for: package)) unless you cancel.",
                isLast: true
            )
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TapJailColor.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(TapJailColor.divider, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func timelineStep(icon: String, label: String, detail: String, isLast: Bool) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 0) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(TapJailColor.black)
                    .frame(width: 28, height: 28)
                    .background(TapJailColor.green)
                    .clipShape(Circle())

                if !isLast {
                    Rectangle()
                        .fill(TapJailColor.divider)
                        .frame(width: 2)
                        .frame(maxHeight: .infinity)
                }
            }
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(label)
                    .font(.tapJail(15, weight: .bold))
                    .foregroundStyle(TapJailColor.white)

                Text(detail)
                    .font(.tapJail(13))
                    .foregroundStyle(TapJailColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.bottom, isLast ? 0 : 16)

            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private static func shortDate(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day())
    }

    /// The timeline promises a reminder only if one can actually be delivered.
    private func refreshReminderPermission() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral, .notDetermined:
            canPromiseReminder = true
        default:
            canPromiseReminder = false
        }
    }

    private func purchaseSummary(for package: Package) -> some View {
        let introTerms = eligibleIntroTerms(for: package)

        return VStack(spacing: 6) {
            Text("YOU WILL BE BILLED")
                .font(.tapJail(12, weight: .bold))
                .foregroundStyle(TapJailColor.muted)
                .tracking(1.2)

            if let introTerms {
                Text(introTerms.offerSummary())
                    .font(.tapJail(28, weight: .bold))
                    .foregroundStyle(TapJailColor.white)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Text("then \(package.storeProduct.localizedPriceString) \(billingUnit(for: package))")
                    .font(.tapJail(18, weight: .bold))
                    .foregroundStyle(TapJailColor.muted)
                    .multilineTextAlignment(.center)
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(package.storeProduct.localizedPriceString)
                        .font(.tapJail(46, weight: .bold))
                        .foregroundStyle(TapJailColor.white)

                    Text(billingUnit(for: package))
                        .font(.tapJail(18, weight: .bold))
                        .foregroundStyle(TapJailColor.muted)
                }
            }

            Text(planName(for: package))
                .font(.tapJail(15))
                .foregroundStyle(TapJailColor.muted)
        }
        .accessibilityElement(children: .combine)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .background(TapJailColor.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(TapJailColor.divider, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func purchaseButton(for package: Package) -> some View {
        Button {
            Task {
                await purchases.purchase(package: package)
            }
        } label: {
            Text(purchaseButtonTitle(for: package))
                .font(.tapJail(17, weight: .bold))
                .foregroundStyle(TapJailColor.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(TapJailColor.green)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(purchases.isLoading)
    }

    private func renewalDisclosure(for package: Package) -> some View {
        Group {
            if isLifetime(package) {
                Text("This is a one-time purchase charged to your Apple ID.")
            } else if let introTerms = eligibleIntroTerms(for: package) {
                Text(
                    introTerms.renewalDisclosure(
                        regularPrice: package.storeProduct.localizedPriceString,
                        billingUnit: billingUnit(for: package)
                    )
                )
            } else {
                Text(
                    "Payment will be charged to your Apple ID at confirmation. "
                    + "The subscription automatically renews for \(package.storeProduct.localizedPriceString) "
                    + "\(billingUnit(for: package)) unless canceled at least 24 hours before the current period ends. "
                    + "Manage or cancel in your App Store account settings."
                )
            }
        }
        .font(.tapJail(12))
        .foregroundStyle(TapJailColor.muted)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var restoreButton: some View {
        Button {
            Task {
                await purchases.restore()
            }
        } label: {
            Text("Restore Purchases")
                .font(.tapJail(15, weight: .bold))
                .foregroundStyle(TapJailColor.white)
                .frame(minHeight: 44)
        }
        .buttonStyle(.plain)
        .disabled(purchases.isLoading)
    }

    private var legalLinks: some View {
        HStack(spacing: 24) {
            Link("Privacy Policy", destination: TapJailConstants.Legal.privacyPolicyURL)
            Link("Terms of Use", destination: TapJailConstants.Legal.termsOfUseURL)
        }
        .font(.tapJail(13, weight: .bold))
        .foregroundStyle(TapJailColor.muted)
    }

    private var unavailableState: some View {
        VStack(spacing: 14) {
            Text("Subscriptions are unavailable right now.")
                .font(.tapJail(17, weight: .bold))
                .foregroundStyle(TapJailColor.white)

            Text("Check your connection and try again.")
                .font(.tapJail(14))
                .foregroundStyle(TapJailColor.muted)

            Button("Try Again") {
                Task {
                    await purchases.refresh()
                }
            }
            .font(.tapJail(15, weight: .bold))
            .foregroundStyle(TapJailColor.green)
            .frame(minHeight: 44)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(TapJailColor.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func selectDefaultPackage() {
        guard selectedPackageIdentifier == nil || selectedPackage == nil else {
            return
        }

        selectedPackageIdentifier = packages.first {
            $0.storeProduct.productIdentifier.lowercased().contains(
                TapJailConstants.RevenueCat.ProductID.yearly
            )
        }?.identifier ?? packages.first?.identifier
    }

    private func planName(for package: Package) -> String {
        let identifier = package.storeProduct.productIdentifier.lowercased()

        if identifier.contains(TapJailConstants.RevenueCat.ProductID.yearly) {
            return "TapJail Pro — Yearly"
        }
        if identifier.contains(TapJailConstants.RevenueCat.ProductID.monthly) {
            return "TapJail Pro — Monthly"
        }
        if identifier.contains(TapJailConstants.RevenueCat.ProductID.weekly) {
            return "TapJail Pro — Weekly"
        }
        if identifier.contains(TapJailConstants.RevenueCat.ProductID.lifetime) {
            return "TapJail Pro — Lifetime"
        }
        return package.storeProduct.localizedTitle
    }

    private func billingUnit(for package: Package) -> String {
        let identifier = package.storeProduct.productIdentifier.lowercased()

        if identifier.contains(TapJailConstants.RevenueCat.ProductID.yearly) {
            return "per year"
        }
        if identifier.contains(TapJailConstants.RevenueCat.ProductID.monthly) {
            return "per month"
        }
        if identifier.contains(TapJailConstants.RevenueCat.ProductID.weekly) {
            return "per week"
        }
        if identifier.contains(TapJailConstants.RevenueCat.ProductID.lifetime) {
            return "one time"
        }
        return "for this purchase"
    }

    private func billingDescription(for package: Package) -> String {
        if isLifetime(package) {
            return "One-time purchase"
        }

        let price = package.storeProduct.localizedPriceString
        let regularPrice = "Billed \(price) \(billingUnit(for: package))"
        guard let introTerms = eligibleIntroTerms(for: package) else {
            return regularPrice
        }

        return "\(introTerms.offerSummary()), then billed \(price) \(billingUnit(for: package))"
    }

    private func purchaseButtonTitle(for package: Package) -> String {
        if let introTerms = eligibleIntroTerms(for: package) {
            return introTerms.buttonTitle()
        }

        if isLifetime(package) {
            return "Commit to My Time - \(package.storeProduct.localizedPriceString)"
        }

        return "Start My Commitment - \(package.storeProduct.localizedPriceString) \(billingUnit(for: package))"
    }

    private func refreshIntroEligibility() async {
        var statuses: [String: IntroEligibilityStatus] = [:]
        for package in packages {
            let product = package.storeProduct
            statuses[product.productIdentifier] = await Purchases.shared.checkTrialOrIntroDiscountEligibility(
                product: product
            )
        }
        introEligibility = statuses
    }

    /// Shows an introductory offer only when StoreKit has one and RevenueCat says this user can receive it.
    /// Unknown eligibility keeps the regular price, so the paywall does not advertise a trial the user cannot get.
    private func eligibleIntroTerms(for package: Package) -> IntroOfferTerms? {
        let product = package.storeProduct
        guard introEligibility[product.productIdentifier] == .eligible,
              let discount = product.introductoryDiscount,
              discount.type == .introductory,
              let paymentMode = IntroOfferPaymentMode(paymentMode: discount.paymentMode),
              let periodUnit = IntroOfferPeriodUnit(unit: discount.subscriptionPeriod.unit) else {
            return nil
        }

        return IntroOfferTerms(
            paymentMode: paymentMode,
            localizedPriceString: discount.localizedPriceString,
            periodValue: discount.subscriptionPeriod.value,
            periodUnit: periodUnit,
            numberOfPeriods: discount.numberOfPeriods
        )
    }

    private func isLifetime(_ package: Package) -> Bool {
        package.storeProduct.productIdentifier.lowercased().contains(
            TapJailConstants.RevenueCat.ProductID.lifetime
        )
    }

    private func isYearly(_ package: Package) -> Bool {
        package.storeProduct.productIdentifier.lowercased().contains(
            TapJailConstants.RevenueCat.ProductID.yearly
        )
    }

    private func isWeekly(_ package: Package) -> Bool {
        package.storeProduct.productIdentifier.lowercased().contains(
            TapJailConstants.RevenueCat.ProductID.weekly
        )
    }
}

extension View {
    func requiresPro() -> some View {
        self.modifier(ProEntitlementModifier())
    }
}

private extension IntroOfferPaymentMode {
    init?(paymentMode: StoreProductDiscount.PaymentMode) {
        switch paymentMode {
        case .freeTrial:
            self = .freeTrial
        case .payUpFront:
            self = .payUpFront
        case .payAsYouGo:
            self = .payAsYouGo
        @unknown default:
            return nil
        }
    }
}

private extension IntroOfferPeriodUnit {
    init?(unit: SubscriptionPeriod.Unit) {
        switch unit {
        case .day:
            self = .day
        case .week:
            self = .week
        case .month:
            self = .month
        case .year:
            self = .year
        @unknown default:
            return nil
        }
    }
}

private struct ProEntitlementModifier: ViewModifier {
    @EnvironmentObject private var purchases: PurchaseManager
    @State private var showPaywall = false

    func body(content: Content) -> some View {
        content
            .disabled(!purchases.isPro)
            .onTapGesture {
                if !purchases.isPro {
                    showPaywall = true
                }
            }
            .fullScreenCover(isPresented: $showPaywall) {
                TapJailPaywallView()
            }
            .onChange(of: purchases.isPro) { _, isPro in
                if isPro {
                    showPaywall = false
                }
            }
    }
}
