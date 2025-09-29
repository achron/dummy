import Foundation

enum NotificationTrackingEventType: String {
    case received
    case delivered
    case clicked
    case impression
    case dismissed
    case deepLink

    init?(type: String) {
        switch type.lowercased() {
        case "received":
            self = .received
        case "delivered":
            self = .delivered
        case "clicked":
            self = .clicked
        case "impression":
            self = .impression
        case "dismissed":
            self = .dismissed
        case "deep_link", "deep-link", "deeplink":
            self = .deepLink
        default:
            return nil
        }
    }

    var payloadValue: String {
        switch self {
        case .received:
            return "notification-received"
        case .delivered:
            return "notification-delivered"
        case .clicked:
            return "notification-clicked"
        case .impression:
            return "notification-impression"
        case .dismissed:
            return "notification-dismissed"
        case .deepLink:
            return "notification-deep-link"
        }
    }
}

struct NotificationTrackingPayloadBuilder {

    static func payload(from userInfo: [AnyHashable: Any], eventType: NotificationTrackingEventType) -> [String: Any] {
        let campaignId = userInfo["psa_campaign_id"] as? String
        let club = userInfo["club"] as? String
        let environment = userInfo["environment"] as? String
        let customerKey = userInfo["customer_key"] as? String
        let clickURL = userInfo["click_url"] as? String
        let domainUserId = userInfo["_id"] as? String
        let userId = Preference.userId.isEmpty ? nil : Preference.userId

        var payload: [String: Any] = [
            "campaign_id": campaignId ?? NSNull(),
            "user_id": userId ?? NSNull(),
            "event_type": eventType.payloadValue,
            "club": club ?? NSNull(),
            "environment": environment ?? NSNull(),
            "customer_key": customerKey ?? NSNull(),
            "reasons": NSNull(),
            "campaign_source": "PUSH-NOTIFICATION",
            "platform_name": "ios",
            "click_url": clickURL ?? NSNull(),
            "domain_userid": domainUserId ?? NSNull()
        ]

        if let pnType = userInfo["pn_type"] {
            payload["pn_type"] = pnType
        }

        if let title = userInfo["title"] {
            payload["title"] = title
        }

        if let body = userInfo["body"] {
            payload["body"] = body
        }

        return payload
    }
}
