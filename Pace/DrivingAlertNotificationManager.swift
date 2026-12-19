import UserNotifications

final class DrivingAlertNotificationManager: NSObject, UNUserNotificationCenterDelegate {
    static let shared = DrivingAlertNotificationManager()

    private let categoryIdentifier = "DRIVING_ALERT"
    private let center = UNUserNotificationCenter.current()

    private override init() {
        super.init()
    }

    func configure() {
        center.delegate = self

        let category = UNNotificationCategory(
            identifier: categoryIdentifier,
            actions: [],
            intentIdentifiers: [],
            options: [.allowInCarPlay]
        )
        center.setNotificationCategories([category])
    }

    func requestAuthorization() {
        center.requestAuthorization(options: [.alert, .sound, .carPlay]) { _, _ in }
    }

    func sendSpeedCameraAlert(corridor: CameraCorridor, distanceFeet: Int?) {
        let content = UNMutableNotificationContent()
        content.title = "Speed Camera Corridor Ahead"
        content.body = corridor.displayName
        content.categoryIdentifier = categoryIdentifier
        content.sound = .default
        content.interruptionLevel = .timeSensitive

        if let distanceFeet {
            content.subtitle = "\(distanceFeet) ft away"
        }

        let request = UNNotificationRequest(
            identifier: "driving-alert-\(corridor.id)",
            content: content,
            trigger: nil
        )

        center.add(request)
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
