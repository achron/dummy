import Foundation

enum InAppNotificationLifecycleEvent: String {
    case impression
    case click
    case dismissed
    case deepLink

    var analyticsValue: String {
        switch self {
        case .impression:
            return "notification-impression"
        case .click:
            return "notification-clicked"
        case .dismissed:
            return "notification-dismissed"
        case .deepLink:
            return "notification-deep-link"
        }
    }
}

enum InAppNotificationDismissReason: String {
    case automatic
    case user
    case action
    case replaced
    case unknown
}

struct InAppNotificationAnalyticsPayloadBuilder {
    private static let dateFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    static func payload(for notification: InAppNotification,
                        event: InAppNotificationLifecycleEvent,
                        metadata: [String: Any]? = nil) -> [String: Any] {
        var payload: [String: Any] = [
            "campaign_id": notification.id,
            "user_id": Preference.userId.isEmpty ? NSNull() : Preference.userId,
            "event_type": event.analyticsValue,
            "campaign_source": "INAPP-NOTIFICATION",
            "platform_name": "ios",
            "title": notification.title,
            "body": notification.message,
            "click_url": notification.deepLink ?? NSNull(),
            "notification_type": notification.type,
            "occurred_at": dateFormatter.string(from: Date())
        ]

        if let screen = PSATracker.shared.currentScreenContextIdentifier() {
            payload["screen_identifier"] = screen
        }

        if let rules = notification.contextRules {
            if !rules.allowedScreens.isEmpty {
                payload["allowed_screens"] = rules.allowedScreens
            }
            if !rules.excludedScreens.isEmpty {
                payload["excluded_screens"] = rules.excludedScreens
            }
        }

        metadata?.forEach { key, value in
            payload[key] = value
        }

        return payload
    }
}

final class InAppNotificationLifecycleTracker {
    static let shared = InAppNotificationLifecycleTracker()

    private init() {}

    func track(event: InAppNotificationLifecycleEvent,
               notification: InAppNotification,
               metadata: [String: Any]? = nil) {
        let payload = InAppNotificationAnalyticsPayloadBuilder.payload(for: notification,
                                                                       event: event,
                                                                       metadata: metadata)
        TrackerManager.shared.notificationLifecycleEvent(data: payload)
    }
}
