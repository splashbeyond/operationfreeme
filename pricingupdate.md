# TapJail pricing, trial and paywall update: execution spec

**Audience:** the coding agent that will implement this, plus the owner for the manual App Store Connect / RevenueCat steps.
**Base branch:** \`FINALREADYVERSION\` (commit \`da6f995\`). This is the shipped app. **Do not** base work on \`main\`, which is the old June MVP.
**Status:** plan confirmed by the owner on Dec 19, 2026. Nothing in this spec has been implemented yet.

Line numbers below refer to \`FINALREADYVERSION\` @ \`da6f995\`. If lines have moved, find the symbol by name.

---

## 0. Confirmed plan (do not change without the owner)

| Item | Decision |
|---|---|
| Paywall type | **Hard paywall stays.** No close or skip button, no exit-offer or discount pop-up. |
| Yearly, \`TapJailYearly\` | **$29.99/year** with a **7-day free trial** (introductory offer, new subscribers) |
| Weekly, \`Weekly\` (second plan on the paywall) | **$2.99/week**, **no trial** |
| Monthly, \`Monthly\` | **$5.99/month**, no trial. Fix in App Store Connect so the listing is clean. **Still not shown on the paywall.** |
| Paywall plans | **Yearly + Weekly only** (current behavior) |

---

## 1. Current state (audited read-only on Dec 19, 2026)

### 1.1 App Store / RevenueCat
- Listing "TapJail: Break Phone Addiction", v1.0, 3 ratings (4.67). In-app purchases shown: TapJail Pro Weekly $4.99, TapJail Yearly $49.99, TapJail Monthly $49.99. No free trial.
- RevenueCat project \`proj8695816f\` ("TapJail"). App Store app \`appea8139cc35\`, bundle \`com.piperstudio.tapjail\`.
- Current offering: \`default\` (\`ofrng8534e62d31\`). Packages:
  - \`$rc_annual\` (\`pkgeb8e4503cc6\`) → \`TapJailYearly\`
  - \`$rc_monthly\` (\`pkgea91da228da\`) → \`Monthly\`
  - \`$rc_weekly\` (\`pkge44d60364a6\`) → \`Weekly\`
- Entitlement: \`TapJail Pro\` (\`entl967d38735c\`), attached to \`Monthly\`, \`TapJailYearly\` and \`Weekly\`.
- All three products are APPROVED and in subscription group "TapJail Unlimited". Intro-offer eligibility is shared across the group.
- \`introductory_offers\` is empty and \`trial_offer\` is null on all three. No promotional, win-back or offer-code offers.
- The RevenueCat dashboard paywall "TapJail V1" (\`pw159471ef67044743\`) and flow \`wf85652fd40a1343d0\` are **not rendered by the app**. The app uses its own SwiftUI paywall.
- No experiments or targeting rules.

### 1.2 Code map
| File | Relevant facts |
|---|---|
| \`TapJail/App/TapJailApp.swift\` | \`Purchases.configure(withAPIKey:)\` in \`init()\`. |
| \`TapJail/App/RootView.swift\` | Line 29: non-Pro users who finished onboarding see \`TapJailPaywallView()\`. This is the hard gate. |
| \`TapJail/App/OnboardingView.swift\` | 1,973 lines. \`totalSteps = 23\` (line 56). Step switch at lines 152–175: \`case 8: screenTimeScreen\`, \`case 9: analyzingScreen\`, …, \`case 18: reviewScreen\`, \`default: paywallScreen\`. \`screenTimeHours\` state at line 25 (slider 1...12, step 0.5, line 725). \`paywallScreen\` at line 1760 renders \`TapJailPaywallView(onEntitlementUnlocked: finishOnboardingIfEntitled)\`. |
| \`TapJail/App/OnboardingView.swift\` review screen | \`reviewScreen\` at line 1314. Custom 5-star picker. \`SKStoreReviewController.requestReview(in:)\` only fires when \`star >= 4\` (lines ~1338–1341). Unattributed testimonial at line 1357: \`quoteCard(text: "My screen time dropped from 6 hours to under 2. …")\`. \`starRating\` state at line 51. |
| \`TapJail/RevenueCat/PaywallView.swift\` | 557 lines. \`packages\` (lines 11–21) filters \`offerings.current?.availablePackages\` to \`isYearly(package) || isWeekly(package)\` and sorts Yearly first. \`timeBackCard\` at line 113. "BEST VALUE" badge at line 282. "YOU WILL BE BILLED" summary at line ~326. \`purchaseButton\` ~line 360. \`renewalDisclosure(for:)\` line 379. \`purchaseButtonTitle(for:)\` line 503 returns \`"Start My Commitment - <price> <unit>"\`. No close button. |
| \`TapJail/RevenueCat/PurchaseManager.swift\` | \`purchase(package:)\` calls \`Purchases.shared.purchase(package:)\` and ignores \`result.userCancelled\`. \`isPro\`, \`offerings\`, \`customerInfo\`. |
| \`TapJail/Shared/TapJailConstants.swift\` | \`RevenueCat.proEntitlement = "TapJail Pro"\`. \`ProductID\` matchers are substrings: \`weekly\`, \`monthly\`, \`yearly\`, \`lifetime\`. \`StorageKey\` list is the place for new persisted keys. \`appGroupID = "group.com.piperstudio.tapjail"\`. |
| \`TapJail/App/JailController.swift\` | \`commitBudgetDraft()\` (line 180) calls \`startDailyBudget()\` (line 197). \`startDailyBudget(minutes:)\` line 261 sets \`isBudgetMonitoring = true\` on success (line 361). \`completeBreakout()\` line 221. \`completeOnboarding()\` line 423. \`requestNotificationPermission()\` line 647. |
| \`TapJail/App/LockView.swift\` | "Lock It In" confirmation (line ~467) commits the daily configuration via \`commitBudgetDraft()\`. Setup guide shown when \`!hasSeenSetupGuide && hasSeenOnboarding && !isBudgetMonitoring\`. |

Build facts: \`project.pbxproj\` uses explicit file references (objectVersion 60, **not** synchronized groups), so **every new Swift file must be added to the Xcode project**. Bundle \`com.piperstudio.tapjail\`, iOS 17.0 minimum, RevenueCat SDK \`purchases-ios-spm\` 5.77.0. There is no \`.storekit\` file and no unit-test target.

### 1.3 PR #1 (closed unmerged Dec 4, 2026)
Branch \`cursor/paywall-intro-offer-a73a\`, commit \`560ee92\` "Show StoreKit introductory offers on the paywall", one commit on top of \`da6f995\`. It adds:
- \`TapJail/RevenueCat/IntroOfferCopy.swift\`: \`IntroOfferTerms\`, \`IntroOfferPaymentMode\`, \`IntroOfferPeriodUnit\`. Builds "Free for 7 days", button "Start Free Trial", and a trial renewal disclosure from StoreKit values.
- \`PaywallView.swift\`: \`introEligibility\` state, \`refreshIntroEligibility()\` using \`Purchases.shared.checkTrialOrIntroDiscountEligibility(product:)\`, and \`eligibleIntroTerms(for:)\`, which returns terms only when eligibility is \`.eligible\` and \`introductoryDiscount.type == .introductory\`. Trial text appears in the plan card, the summary card, the button and the disclosure.
- \`Scripts/RunIntroOfferCopyTests.swift\`: standalone Swift tests for the copy.
- \`project.pbxproj\`: registers \`IntroOfferCopy.swift\`.

The PR was never compiled as an iOS app (no Xcode on the machine that made it).

---

## 2. Part A: Owner manual steps (App Store Connect and RevenueCat)

The coding agent must **not** change App Store Connect or RevenueCat. List these in the PR description as owner to-dos.

### A1. App Store Connect → TapJail → Subscriptions → group "TapJail Unlimited"
1. **\`TapJailYearly\` (TapJail Yearly):** change the US price from $49.99 to **$29.99**. Then add an **Introductory Offer**: type *Free*, duration *1 week* (7 days), eligible *new subscribers*, all countries or US first, no end date.
2. **\`Weekly\` (TapJail Pro Weekly):** change the US price from $4.99 to **$2.99**. No introductory offer.
3. **\`Monthly\` (TapJail Monthly):** change the US price from $49.99 to **$5.99**. No introductory offer.
4. For price **decreases**, choose to keep the current price for existing subscribers if App Store Connect asks. There is 1 active subscriber.
5. Check that the localized prices in other countries look sensible after the US base price changes.

### A2. RevenueCat dashboard (project \`proj8695816f\`)
1. No product, offering, package or entitlement changes are needed. The identifiers stay the same.
2. After A1, confirm the products show the new prices and that \`TapJailYearly\` shows the 7-day trial. Use the product store-state view or refresh.
3. Optional cleanup: the unused dashboard paywall "TapJail V1" still contains "80% OFF", "Billed as $49.99 / year", "$4.99 / week" and "$0.96 / week". The app doesn't show it, but fix or leave those strings so they don't confuse later work.

### A3. Release order
- The owner does A1 before or alongside the build. The app reads live StoreKit prices and offers, so no code depends on the order.
- Don't start the planned ~$50 US Apple Search Ads test until the new prices and trial are live **and** the new build is approved.

---

## 3. Part B: Coding agent tasks (Swift / Xcode)

Work on a new branch off \`FINALREADYVERSION\`, e.g. \`feature/pricing-trial-paywall\`. Open a PR into \`FINALREADYVERSION\`. Do not merge. Do not touch \`main\`.

### B0. Port PR #1
- Cherry-pick \`560ee92\` onto the new branch (\`git cherry-pick 560ee92\`). It should apply cleanly because its parent is \`da6f995\`.
- Build the app target in Xcode. Fix any compile errors from the RevenueCat 5.77.0 API (\`checkTrialOrIntroDiscountEligibility\`, \`IntroEligibilityStatus\`, \`StoreProductDiscount\`).
- Keep the rule from PR #1: show trial copy **only** when StoreKit has an introductory offer **and** RevenueCat eligibility is \`.eligible\`. Unknown or ineligible means regular price copy.
- Run \`swift Scripts/RunIntroOfferCopyTests.swift\` if the script is self-contained. Otherwise compile it together with \`IntroOfferCopy.swift\`, as the PR describes.

### B1. Keep the hard paywall
- Do not add a close, skip or "later" button to \`TapJailPaywallView\`.
- Do not add exit offers, discount pop-ups or win-back prompts.
- Keep Restore Purchases, Privacy Policy and Terms of Use links.

### B2. Paywall plans and copy
- Keep the Yearly + Weekly filter (lines 11–21). Monthly stays hidden.
- Weekly has no trial, so it keeps regular copy: "Billed <live price> per week".
- Yearly, when trial-eligible:
  - Plan card: "Free for 7 days, then billed <live yearly price> per year" (from PR #1).
  - Button: keep "Start Free Trial" from PR #1, or use "Try for $0.00". If you use "$0.00", format it with the product's \`priceFormatter\` / locale rather than a hardcoded string, and fall back to "Start Free Trial".
  - Directly under or next to the button: "7 days free, then <live yearly price> per year. Cancel anytime."
  - Disclosure: PR #1's trial disclosure, which states that after the trial the price is charged unless cancelled at least 24 hours before the trial ends, plus the auto-renew terms.
- Optional, nice to have: on the Yearly card show the weekly equivalent, computed as \`yearlyPrice / 52\` and formatted with the product's currency formatter (e.g. "<formatted>/week"). Don't show a savings percentage unless it is computed from the two live prices at runtime.
- **Never hardcode "$29.99", "$2.99", "$5.99", "$49.99", "$4.99" or any savings percent in Swift.** All prices come from \`package.storeProduct\`.

### B3. Dated 3-step trial timeline on the paywall
- Show it only when the **selected** package is Yearly **and** \`eligibleIntroTerms(for:)\` is non-nil **and** its payment mode is \`.freeTrial\`.
- Place it between the plan options and the purchase button, or right above the button.
- Steps, with real calendar dates computed from "today" in the user's locale (\`Date.FormatStyle\` / \`DateFormatter\` with a localized template like "MMM d"):
  1. **Today, <date>**: "Unlock TapJail and set your first daily limit."
  2. **Day 5, <today + 5 days>**: "We'll remind you before your trial ends." Only promise a reminder if notification permission is granted or can still be requested. Otherwise use neutral wording: "Two days before your trial ends."
  3. **Day 7, <today + trial length>**: "Your trial ends and you'll be billed <live yearly price> per year unless you cancel."
- Compute the trial length in days from the StoreKit introductory period (\`subscriptionPeriod\` × \`numberOfPeriods\`), not a hardcoded 7. The reminder day is trial length minus 2 days (so 5 for a 7-day trial). If the trial isn't measured in days or weeks, hide the timeline.
- Put the date math in a small pure helper, e.g. \`TrialTimeline\` in a new file \`TapJail/RevenueCat/TrialTimeline.swift\`, so it can be unit-tested. Add the file to the Xcode project.

### B4. Day-5 trial reminder (local notification)
- When a purchase **starts a free trial**, schedule one local notification.
- Detect a trial start from the purchase result: after \`purchases.purchase(package:)\` succeeds, check \`customerInfo.entitlements[TapJailConstants.RevenueCat.proEntitlement]\`. It's a trial when \`periodType == .trial\` (or \`.intro\`) and \`isActive\`. Use \`expirationDate\` as the trial end.
- Reminder time = \`expirationDate - 2 days\`. Deriving it from the real expiration date keeps it correct in Sandbox, where periods are accelerated.
  - If the reminder time is already in the past (possible in accelerated Sandbox), schedule it halfway between now and \`expirationDate\` instead, or skip it if less than about 60 seconds remain.
- Use a stable identifier, e.g. \`"tapjail.trial-ending-reminder"\`, so it can be replaced and cancelled.
- Copy suggestion: title "Your TapJail trial ends in 2 days", body "You'll be charged <price> on <date> unless you cancel. Keep going if TapJail is helping." Don't put a hardcoded price in the body. Store the localized price at purchase time, or leave the price out.
- Permission: onboarding step 21 already asks for notifications. If permission is denied, skip scheduling silently. Don't block the purchase.
- Cancel the pending reminder if the entitlement is no longer active or no longer a trial when \`customerInfo\` updates (e.g. the user cancelled and it expired, or it converted). Checking in \`PurchaseManager.apply(_:)\` is fine.
- Put the scheduling logic in a small type, e.g. \`TrialReminderScheduler\`, and keep the date calculation pure and testable.

### B5. Onboarding: "How much is an hour of your time worth?"
- Insert a new step **right after step 8** (\`screenTimeScreen\`, the daily phone-hours slider) and before the current step 9 (\`analyzingScreen\`).
- Implementation note: steps are integer \`case\`s. The cleanest approach is renumbering: new step 9 = time-worth question, then shift every later case by +1 and set \`totalSteps = 24\`. Also update the progress bar, which uses \`totalSteps\`. Alternatively, use a separate inserted-screen flag. Either way, verify every screen is still reachable in order.
- UI, matching the existing onboarding style (\`scrollScreen\`, \`primaryButton\`, \`TapJailColor\`, \`.tapJail\` fonts):
  - Title: "How much is an hour of your time worth?"
  - Preset buttons: **$15, $25, $50, $100**, plus **Custom**. Format preset labels with the user's currency (\`Locale.current.currency\`), keeping the numeric values 15/25/50/100.
  - Custom: a numeric text field (decimal pad) that accepts values greater than 0. Reject 0, negative and non-numeric input, and disable Continue until the value is valid.
  - Continue is disabled until a choice is made.
- Below the choices, or on the next screen, show the result: "At <dailyHours> h/day and <hourly rate>/hour, your phone time is worth about <yearly cost> a year."
  - **Yearly cost = \`screenTimeHours × 365 × hourlyRate\`.** Use the user's own inputs only. No assumed values.
  - Format the result as currency with 0 fraction digits.
  - Add a small honest caption such as "Based on the hours and hourly value you entered."
- Persist in the app group defaults (\`group.com.piperstudio.tapjail\`), adding keys to \`TapJailConstants.StorageKey\`:
  - \`onboardingDailyPhoneHours\` (Double, \`screenTimeHours\`)
  - \`onboardingHourlyTimeValue\` (Double)
  - Optionally \`onboardingYearlyTimeCost\` (Double), or recompute it.
  - Save when the user continues past the new step, and save \`screenTimeHours\` at the same time.
- Put the math in a pure helper, e.g. \`TimeWorthCalculator.yearlyCost(dailyHours:hourlyRate:)\` in a new file \`TapJail/Shared/TimeWorthCalculator.swift\`, added to the Xcode project.

### B6. Paywall value-anchor line
- In \`TapJailPaywallView\`, if both saved values exist and are > 0, show a line near the header or above the plans, e.g.:
  - "You estimated your phone time is worth about <yearly cost> a year."
  - If Yearly is selected: "TapJail Pro Yearly is <live yearly price> a year."
- Use the live StoreKit price for the selected or yearly package. Don't compute or display a "Nx cheaper" claim unless it is derived from live values, and keep the wording factual.
- If the values are missing (e.g. users who onboarded before this update and land on the hard paywall in \`RootView\`), **hide the line**. Don't show defaults.
- Keep the existing "365 hours a year" \`timeBackCard\` unless it conflicts visually. If both show, make sure they don't contradict each other.

### B7. Review prompt cleanup
- Remove the star-rating gate from onboarding:
  - Delete the custom star picker and the \`if star >= 4\` logic in \`reviewScreen\` (line 1314).
  - Delete the unattributed testimonial at line 1357 unless the owner supplies a verified, real quote. Default: **remove it**.
  - Simplest: remove the whole \`reviewScreen\` step and renumber, adjusting \`totalSteps\`. Or replace it with a neutral, non-review screen. Don't ask for a rating anywhere in onboarding.
  - Remove \`starRating\` (line 51) if unused, and \`import StoreKit\` from \`OnboardingView.swift\` if nothing else uses it.
- Add a native review request **after real use**, triggered once:
  - Trigger A: the first time the daily lock setup succeeds, i.e. \`startDailyBudget(minutes:)\` succeeds and \`isBudgetMonitoring\` becomes true (line 361), after the user taps "Lock It In" in \`LockView\`.
  - Trigger B: the first completed breakout, i.e. \`completeBreakout()\` (line 221).
  - Whichever happens first. Fire at most once per app version, tracked with a stored key such as \`reviewRequestedForVersion\`.
  - Delay about 1.5–2 seconds after the success moment so it doesn't interrupt. Don't call it directly from a button action handler in a way that interrupts a task.
  - Use SwiftUI's \`@Environment(\.requestReview)\` where practical, or \`SKStoreReviewController.requestReview(in:)\` / \`AppStore.requestReview(in:)\` with the active \`UIWindowScene\`.
  - Never gate on sentiment and never show a custom rating UI.

### B8. StoreKit configuration file for local testing
- Add \`TapJail/Resources/TapJail.storekit\` (or at the repo root) with subscription group "TapJail Unlimited" and three auto-renewable products:
  - \`TapJailYearly\`: 1 year, $29.99, introductory offer free for 1 week.
  - \`Weekly\`: 1 week, $2.99, no introductory offer.
  - \`Monthly\`: 1 month, $5.99, no introductory offer.
- Select it in the \`TapJail\` scheme's Run options (StoreKit Configuration) for local testing. Don't ship behavior that depends on it.
- Note: RevenueCat needs its own setup to see StoreKit Testing purchases. If RevenueCat can't validate local StoreKit Testing purchases, use Sandbox on a real device for purchase QA.

### B9. Tests
- There is no XCTest target. Either add a unit-test target \`TapJailTests\`, or add standalone scripts in \`Scripts/\` like \`RunIntroOfferCopyTests.swift\`, and say which in the PR.
- Cover:
  1. **Intro copy** (PR #1 tests): "Free for 7 days", the renewal disclosure uses the passed-in localized price, and no hardcoded prices.
  2. **Time-worth math:** \`yearlyCost(dailyHours: 4, hourlyRate: 25) == 36_500\`; \`3 × 365 × 15 = 16_425\`; invalid hourly rates (0, negative) are rejected.
  3. **Timeline dates:** for a fixed "today" and a 7-day trial, the reminder date is today + 5 and the billing date is today + 7. Also test a 1-week period representation.
  4. **Reminder scheduling date:** \`expiration - 2 days\`, plus the past-reminder fallback.

---

## 4. Acceptance criteria
1. The app builds in Xcode with no new warnings that point to errors. All targets compile.
2. \`IntroOfferCopy.swift\` from \`560ee92\` is present and used by \`PaywallView.swift\`.
3. With a trial-eligible Sandbox or StoreKit Testing account:
   - Yearly shows the trial ("Free for 7 days"), the live yearly price after the trial, and the dated 3-step timeline.
   - The button starts the trial. Weekly shows no trial.
4. With a trial-ineligible account (already used an intro offer in the group), Yearly shows the regular price with no trial wording and no timeline.
5. Starting the Yearly trial schedules exactly one pending reminder, identified by \`tapjail.trial-ending-reminder\`, timed 2 days before the trial expiration.
6. The paywall still has no close or skip button, and no exit offer appears.
7. The paywall still shows only Yearly and Weekly.
8. Onboarding shows the time-worth question right after the daily-hours slider. Presets and custom input work. The yearly cost equals \`dailyHours × 365 × hourlyRate\` from the user's inputs and survives relaunch.
9. The paywall shows the value-anchor line only when saved inputs exist, using the live StoreKit price.
10. Onboarding has no rating prompt, no star gate and no unattributed testimonial.
11. The native review prompt is requested at most once per version, after the first successful lock setup or first completed breakout.
12. No price strings or savings percentages are hardcoded in Swift. Check with \`rg -n '\\$[0-9]' TapJail --glob '*.swift'\`. The only allowed hits are unrelated UI text, which must be explained in the PR.
13. The \`.storekit\` file exists and lists the three products with the prices and trial above.
14. Tests for intro copy, time-worth math and timeline dates pass.

---

## 5. Sandbox iPhone QA checklist (owner or tester, real device)
Setup: create a Sandbox Apple Account in App Store Connect → Users and Access → Sandbox. Sign in under Settings → Developer → Sandbox Apple Account on the iPhone. Install the new build.

- [ ] Fresh install → onboarding → daily-hours slider → **time-worth question appears next**. Pick $25, then try Custom with "0" (Continue stays disabled) and "32.5" (accepted).
- [ ] Finish onboarding → hard paywall appears. **No close or skip button.**
- [ ] Paywall shows **Yearly** and **Weekly** only.
- [ ] Yearly: trial wording, "then <price> per year", and the timeline with **today**, **today + 5** and **today + 7** dates. Check the price matches App Store Connect ($29.99 once A1 is done).
- [ ] Weekly: <price> per week, no trial wording, no timeline ($2.99 once A1 is done).
- [ ] Value-anchor line shows the cost computed from the entered hours and rate.
- [ ] Start the Yearly trial → app unlocks → onboarding completes → Lock screen.
- [ ] Settings → Notifications allowed: a pending trial reminder exists. In Sandbox the trial is accelerated, so confirm it fires before the trial ends. Use a debug log of pending notification requests if needed.
- [ ] Deny notifications: starting the trial still works, and no crash.
- [ ] Set up the lock (choose apps, set limit, "Lock It In") → native review prompt may appear once, a moment after success. It may not appear because of Apple's 3-per-year limit. That's OK.
- [ ] Complete a breakout → no second review prompt in the same version.
- [ ] No rating prompt anywhere in onboarding.
- [ ] Restore Purchases works on the paywall.
- [ ] Let the Sandbox subscription expire → the hard paywall returns. An account that already used the trial sees Yearly **without** trial wording.
- [ ] App Store listing (after A1): Weekly, Yearly and Monthly show the new prices.

---

## 6. Out of scope
- Changing the tap mechanic, budgets or extensions.
- Exit offers, win-back offers, promotional offers.
- RevenueCat dashboard paywall redesign (the app doesn't use it).
- Any change to \`main\`.
- Posting, submitting to App Review, or changing App Store Connect or RevenueCat. Those are owner actions.
