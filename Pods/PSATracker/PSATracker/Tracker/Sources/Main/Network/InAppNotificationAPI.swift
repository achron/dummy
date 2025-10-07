import Foundation
import UIKit

class InAppNotificationAPI {
    static let shared = InAppNotificationAPI()
    private init() {}

    private let baseURL = "https://pdev.proemsportsanalytics.com/api/ccgt/inapp/campaign/"

    func fetchNotifications(completion: @escaping ([InAppNotification]?) -> Void) {
        // 1. Create the URL
        guard let url = URL(string: baseURL) else {
            print("Invalid URL")
            completion(nil)
            return
        }

        // 2. Build the URLRequest
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        // 3. Use URLSession
        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                print("Network error: \(error)")
                completion(nil)
                return
            }
            guard let data = data else {
                print("No data received")
                completion(nil)
                return
            }
            do {
                let notifications = try JSONDecoder().decode([InAppNotification].self, from: data)
                completion(notifications)
            } catch {
                print("JSON decode error: \(error)")
                completion(nil)
            }
        }
        task.resume()
    }
}


class InAppNotificationManager {
    static let shared = InAppNotificationManager()

    private weak var presentedController: UIViewController?

    private init() {}

    func shouldDisplay(_ notification: InAppNotification) -> Bool {
        guard PSATracker.shared.shouldDisplayInAppNotificationBanner() else { return false }

        guard let rules = notification.contextRules else {
            return true
        }

        guard let currentContext = PSATracker.shared.currentScreenContextIdentifier() else {
            return rules.allowedScreens.isEmpty
        }

        if !rules.excludedScreens.isEmpty, rules.excludedScreens.contains(currentContext) {
            return false
        }

        if !rules.allowedScreens.isEmpty, !rules.allowedScreens.contains(currentContext) {
            return false
        }

        return true
    }

    func showNotification(_ notification: InAppNotification,
                          deepLinkHandler: ((URL) -> Bool)? = nil) {
        guard shouldDisplay(notification) else { return }

        let lowercaseType = notification.type.lowercased()
        switch lowercaseType {
        case "basic":
            presentController(BasicInAppNotificationViewController(notification: notification),
                              notification: notification,
                              deepLinkHandler: deepLinkHandler)
        case "banner":
            presentBasic(notification, deepLinkHandler: deepLinkHandler)
        case "interstitial":
            presentController(InterstitialInAppNotificationViewController(notification: notification),
                              notification: notification,
                              deepLinkHandler: deepLinkHandler)
        case "leadgen":
            presentController(LeadgenInAppNotificationViewController(notification: notification),
                              notification: notification,
                              deepLinkHandler: deepLinkHandler)
        case "rating":
            presentController(RatingInAppNotificationViewController(notification: notification),
                              notification: notification,
                              deepLinkHandler: deepLinkHandler)
        case "html":
            presentController(HTMLInAppNotificationViewController(notification: notification),
                              notification: notification,
                              deepLinkHandler: deepLinkHandler)
        default:
            presentBasic(notification, deepLinkHandler: deepLinkHandler)
        }
    }

    private func presentBasic(_ notification: InAppNotification,
                              deepLinkHandler: ((URL) -> Bool)?) {
        InAppNotificationBannerWindow.shared.present(notification: notification) { [weak self] deepLink in
            self?.handleDeepLinkIfNeeded(deepLink,
                                         notification: notification,
                                         deepLinkHandler: deepLinkHandler)
        }
    }

    private func presentController(_ controller: BaseInAppNotificationViewController,
                                   notification: InAppNotification,
                                   deepLinkHandler: ((URL) -> Bool)?) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }

            let presentationBlock = {
                controller.deepLinkAction = { [weak self] link in
                    self?.handleDeepLinkIfNeeded(link,
                                                 notification: notification,
                                                 deepLinkHandler: deepLinkHandler)
                }

                controller.onDismiss = { [weak self] _ in
                    self?.presentedController = nil
                }

                guard let presenter = UIApplication.topMostViewController() else { return }
                presenter.present(controller, animated: false)
                self.presentedController = controller
            }

            if let baseController = self.presentedController as? BaseInAppNotificationViewController {
                baseController.handleDismiss(reason: .replaced, animated: false) { [weak self] in
                    self?.presentedController = nil
                    presentationBlock()
                }
                return
            }

            if let presentedController = self.presentedController {
                presentedController.dismiss(animated: false) { [weak self] in
                    self?.presentedController = nil
                    presentationBlock()
                }
                return
            }

            presentationBlock()
        }
    }

    private func handleDeepLinkIfNeeded(_ deepLink: String,
                                         notification: InAppNotification,
                                         deepLinkHandler: ((URL) -> Bool)?) {
        guard let url = URL(string: deepLink) else { return }
        let handledByExternal = deepLinkHandler?(url) ?? false
        if handledByExternal { return }

        let handledByTracker = PSATracker.shared.handleInAppNotificationDeepLink(url)
        if !handledByTracker {
            UIApplication.shared.open(url)
        }
    }
}

// TODO: Example of usage

/*
InAppNotificationAPI.shared.fetchNotifications { notifications in
    if let first = notifications?.first {
        InAppNotificationManager.shared.showNotification(first)
    }
}
*/