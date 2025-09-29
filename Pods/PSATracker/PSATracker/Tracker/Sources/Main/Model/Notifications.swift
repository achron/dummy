import Foundation

struct NotificationContextRules: Decodable {
    let allowedScreens: [String]
    let excludedScreens: [String]

    enum CodingKeys: String, CodingKey {
        case allowedScreens = "allowed_screens"
        case excludedScreens = "excluded_screens"
        case includeScreens = "include_screens"
        case excludeScreens = "exclude_screens"
        case allow
        case deny
    }

    init(allowedScreens: [String] = [], excludedScreens: [String] = []) {
        self.allowedScreens = allowedScreens
        self.excludedScreens = excludedScreens
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        allowedScreens = NotificationContextRules.decodeScreens(from: container, keys: [.allowedScreens, .includeScreens, .allow])
        excludedScreens = NotificationContextRules.decodeScreens(from: container, keys: [.excludedScreens, .excludeScreens, .deny])
    }

    static func decodeScreens(from container: KeyedDecodingContainer<CodingKeys>, keys: [CodingKeys]) -> [String] {
        for key in keys {
            if let values = try? container.decodeIfPresent([String].self, forKey: key), let values = values {
                return values
            }
        }
        return []
    }
}

struct InAppNotification: Decodable {
    let id: String
    let title: String
    let message: String
    let imageUrl: String?
    let deepLink: String?
    let type: String   // e.g. "modal", "banner"
    let contextRules: NotificationContextRules?

    private enum CodingKeys: String, CodingKey {
        case id
        case title
        case message
        case imageUrl
        case deepLink
        case type
        case contextRules = "context_rules"
        case meta
    }

    init(id: String,
         title: String,
         message: String,
         imageUrl: String?,
         deepLink: String?,
         type: String,
         contextRules: NotificationContextRules?) {
        self.id = id
        self.title = title
        self.message = message
        self.imageUrl = imageUrl
        self.deepLink = deepLink
        self.type = type
        self.contextRules = contextRules
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        message = try container.decode(String.self, forKey: .message)
        imageUrl = try container.decodeIfPresent(String.self, forKey: .imageUrl)
        deepLink = try container.decodeIfPresent(String.self, forKey: .deepLink)
        type = try container.decodeIfPresent(String.self, forKey: .type) ?? "banner"

        if let rules = try container.decodeIfPresent(NotificationContextRules.self, forKey: .contextRules) {
            contextRules = rules
        } else if let metaContainer = try? container.nestedContainer(keyedBy: NotificationContextRules.CodingKeys.self, forKey: .meta) {
            let allowed = NotificationContextRules.decodeScreens(from: metaContainer, keys: [.allowedScreens, .includeScreens, .allow])
            let excluded = NotificationContextRules.decodeScreens(from: metaContainer, keys: [.excludedScreens, .excludeScreens, .deny])
            contextRules = (allowed.isEmpty && excluded.isEmpty) ? nil : NotificationContextRules(allowedScreens: allowed, excludedScreens: excluded)
        } else {
            contextRules = nil
        }
    }
}
