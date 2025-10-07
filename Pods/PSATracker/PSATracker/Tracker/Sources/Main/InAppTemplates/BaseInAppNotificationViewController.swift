import UIKit

class BaseInAppNotificationViewController: UIViewController, UIGestureRecognizerDelegate {

    let notification: InAppNotification
    var deepLinkAction: ((String) -> Void)?
    var onDismiss: ((InAppNotificationDismissReason) -> Void)?

    private var hasTrackedImpression = false
    private var hasTrackedDismiss = false
    private weak var backgroundDismissContainer: UIView?

    init(notification: InAppNotification, deepLinkAction: ((String) -> Void)? = nil) {
        self.notification = notification
        self.deepLinkAction = deepLinkAction
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .overFullScreen
        modalTransitionStyle = .crossDissolve
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        trackImpressionIfNeeded()
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        if !hasTrackedDismiss {
            handleDismiss(reason: .unknown)
        }
    }

    func handlePrimaryAction(metadata: [String: Any]? = nil) {
        InAppNotificationLifecycleTracker.shared.track(event: .click,
                                                       notification: notification,
                                                       metadata: metadata)
        triggerDeepLinkIfNeeded()
        handleDismiss(reason: .action)
    }

    func triggerDeepLinkIfNeeded() {
        guard let link = notification.deepLink else { return }
        InAppNotificationLifecycleTracker.shared.track(event: .deepLink,
                                                      notification: notification,
                                                      metadata: ["deep_link_url": link])
        deepLinkAction?(link)
    }

    func handleDismiss(reason: InAppNotificationDismissReason,
                       animated: Bool = true,
                       completion: (() -> Void)? = nil) {
        guard !hasTrackedDismiss else {
            completion?()
            return
        }
        hasTrackedDismiss = true
        InAppNotificationLifecycleTracker.shared.track(event: .dismissed,
                                                       notification: notification,
                                                       metadata: ["dismiss_reason": reason.rawValue])
        onDismiss?(reason)
        if presentingViewController != nil {
            dismiss(animated: animated, completion: completion)
        } else {
            completion?()
        }
    }

    func configureBackgroundDismissGesture(on view: UIView, ignoringTouchesIn container: UIView? = nil) {
        backgroundDismissContainer = container
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleBackgroundTap))
        tapGesture.cancelsTouchesInView = false
        tapGesture.delegate = self
        view.addGestureRecognizer(tapGesture)
    }

    func loadImage(from urlString: String?, into imageView: UIImageView) {
        guard let urlString, let url = URL(string: urlString) else { return }
        imageView.tag = url.hashValue

        URLSession.shared.dataTask(with: url) { [weak imageView] data, _, _ in
            guard let data, let image = UIImage(data: data) else { return }
            DispatchQueue.main.async {
                guard let imageView, imageView.tag == url.hashValue else { return }
                imageView.image = image
            }
        }.resume()
    }

    @objc
    private func handleBackgroundTap() {
        handleDismiss(reason: .user)
    }

    private func trackImpressionIfNeeded() {
        guard !hasTrackedImpression else { return }
        hasTrackedImpression = true
        InAppNotificationLifecycleTracker.shared.track(event: .impression,
                                                       notification: notification)
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        guard let container = backgroundDismissContainer else { return true }
        let location = touch.location(in: container)
        return !container.bounds.contains(location)
    }
}
