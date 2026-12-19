import Foundation
import RevenueCat
import UserNotifications

/// Schedules one local notification before a free trial ends, and removes it when the
/// entitlement is no longer an active, renewing trial.
enum TrialReminderScheduler {
    private static var identifier: String {
        TapJailConstants.NotificationID.trialEndingReminder
    }

    /// Call after a successful purchase. Schedules only when the Pro entitlement is an active trial.
    static func scheduleIfTrialStarted(customerInfo: CustomerInfo, localizedPrice: String?) {
        guard let entitlement = activeTrialEntitlement(in: customerInfo),
              let expiration = entitlement.expirationDate else {
            return
        }

        Task {
            await schedule(expiration: expiration, localizedPrice: localizedPrice)
        }
    }

    /// Call on every customer info update. Removes the reminder once the trial ended,
    /// converted to a paid period, or was cancelled.
    static func cancelIfNoLongerTrial(customerInfo: CustomerInfo) {
        guard activeTrialEntitlement(in: customerInfo) == nil else { return }
        cancel()
    }

    static func cancel() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
    }

    private static func activeTrialEntitlement(in info: CustomerInfo) -> EntitlementInfo? {
        guard let entitlement = info.entitlements[TapJailConstants.RevenueCat.proEntitlement],
              entitlement.isActive,
              entitlement.willRenew,
              entitlement.periodType == .trial || entitlement.periodType == .intro else {
            return nil
        }
        return entitlement
    }

    private static func schedule(expiration: Date, localizedPrice: String?) async {
        let center = UNUserNotificationCenter.current()

        guard await canNotify(center) else { return }
        guard let timing = TrialReminderTiming.compute(expiration: expiration, now: Date()) else {
            return
        }

        let content = UNMutableNotificationContent()
        switch timing {
        case .standard:
            content.title = "Your TapJail trial ends in \(TrialTimeline.reminderLeadDays) days"
        case .fallback:
            content.title = "Your TapJail trial ends soon"
        }

        let billingDate = expiration.formatted(.dateTime.month(.abbreviated).day())
        if let localizedPrice {
            content.body = "You'll be charged \(localizedPrice) on \(billingDate) unless you cancel. Keep going if TapJail is helping."
        } else {
            content.body = "You'll be charged on \(billingDate) unless you cancel. Keep going if TapJail is helping."
        }
        content.sound = .default

        let interval = max(1, timing.date.timeIntervalSinceNow)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        try? await center.add(request)
    }

    /// Denied permission skips the reminder silently. Onboarding normally asks first;
    /// users who never answered are asked here so the reminder can still be delivered.
    private static func canNotify(_ center: UNUserNotificationCenter) async -> Bool {
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        case .denied:
            return false
        @unknown default:
            return false
        }
    }
}
