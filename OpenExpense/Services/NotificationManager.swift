import Foundation
import UserNotifications

final class ForegroundNotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = ForegroundNotificationDelegate()

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}

enum NotificationManager {
    static let applePayNotificationsKey = "applePayNotificationsEnabled"

    static var isEnabled: Bool {
        if UserDefaults.standard.object(forKey: applePayNotificationsKey) == nil {
            return true
        }
        return UserDefaults.standard.bool(forKey: applePayNotificationsKey)
    }

    static func configureDelegate() {
        UNUserNotificationCenter.current().delegate = ForegroundNotificationDelegate.shared
    }

    static func authorizationStatus() async -> UNAuthorizationStatus {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        return settings.authorizationStatus
    }

    static func requestPermission() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    static func sendApplePayLoggedNotification(
        merchant: String,
        amount: Double,
        categoryName: String,
        cardName: String? = nil
    ) {
        guard isEnabled else { return }

        let content = UNMutableNotificationContent()
        content.title = "Logged \(CurrencyFormatter.format(amount))"
        if let cardName, !cardName.isEmpty {
            content.body = "\(merchant) • \(categoryName) • \(cardName)"
        } else {
            content.body = "\(merchant) • \(categoryName)"
        }
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: "applepay-\(UUID().uuidString)",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }

    static func sendBankNotification(title: String, body: String) {
        guard isEnabled else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let request = UNNotificationRequest(
            identifier: "bank-\(UUID().uuidString)",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }

    static func sendApplePayFailedNotification(merchant: String?) {
        guard isEnabled else { return }
        let content = UNMutableNotificationContent()
        content.title = "Couldn't log Apple Pay tap"
        let cleanMerchant = merchant?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if cleanMerchant.isEmpty {
            content.body = "Amount was unavailable (offline?). Open OpenExpense to add it manually."
        } else {
            content.body = "Missing amount for \(cleanMerchant). Open OpenExpense to add it manually."
        }
        content.sound = .default
        let request = UNNotificationRequest(
            identifier: "applepay-failed-\(UUID().uuidString)",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }
}
