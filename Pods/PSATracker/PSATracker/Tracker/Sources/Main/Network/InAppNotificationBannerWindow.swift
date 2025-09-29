import UIKit

private final class InAppNotificationBannerView: UIView {

    private let titleLabel = UILabel()
    private let messageLabel = UILabel()
    private let actionButton = UIButton(type: .system)
    private let closeButton = UIButton(type: .system)
    private var isActionAvailable = false

    var onAction: (() -> Void)?
    var onClose: (() -> Void)?

    init(notification: InAppNotification) {
        super.init(frame: .zero)
        setupView()
        configure(with: notification)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupView() {
        backgroundColor = .clear

        let blurEffect: UIBlurEffect
        if #available(iOS 13.0, *) {
            blurEffect = UIBlurEffect(style: .systemMaterialDark)
        } else {
            blurEffect = UIBlurEffect(style: .dark)
        }
        let blurView = UIVisualEffectView(effect: blurEffect)
        blurView.translatesAutoresizingMaskIntoConstraints = false
        blurView.clipsToBounds = true
        blurView.layer.cornerRadius = 18
        addSubview(blurView)

        NSLayoutConstraint.activate([
            blurView.leadingAnchor.constraint(equalTo: leadingAnchor),
            blurView.trailingAnchor.constraint(equalTo: trailingAnchor),
            blurView.topAnchor.constraint(equalTo: topAnchor),
            blurView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        let contentStack = UIStackView()
        contentStack.axis = .vertical
        contentStack.spacing = 8
        contentStack.translatesAutoresizingMaskIntoConstraints = false

        titleLabel.font = UIFont.preferredFont(forTextStyle: .headline)
        titleLabel.textColor = .white
        titleLabel.numberOfLines = 2

        messageLabel.font = UIFont.preferredFont(forTextStyle: .subheadline)
        messageLabel.textColor = .white
        messageLabel.numberOfLines = 3

        actionButton.setTitle("Open", for: .normal)
        actionButton.titleLabel?.font = UIFont.preferredFont(forTextStyle: .subheadline)
        actionButton.tintColor = .white
        actionButton.backgroundColor = UIColor.white.withAlphaComponent(0.15)
        actionButton.layer.cornerRadius = 12
        actionButton.contentEdgeInsets = UIEdgeInsets(top: 8, left: 16, bottom: 8, right: 16)
        actionButton.addTarget(self, action: #selector(handleActionTap), for: .touchUpInside)

        if #available(iOS 13.0, *) {
            closeButton.setImage(UIImage(systemName: "xmark"), for: .normal)
        } else {
            closeButton.setTitle("Close", for: .normal)
            closeButton.setTitleColor(.white, for: .normal)
        }
        closeButton.tintColor = .white
        closeButton.contentEdgeInsets = UIEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)
        closeButton.addTarget(self, action: #selector(handleCloseTap), for: .touchUpInside)

        let headerStack = UIStackView(arrangedSubviews: [titleLabel, closeButton])
        headerStack.axis = .horizontal
        headerStack.alignment = .top
        headerStack.spacing = 12

        contentStack.addArrangedSubview(headerStack)
        contentStack.addArrangedSubview(messageLabel)
        contentStack.addArrangedSubview(actionButton)

        blurView.contentView.addSubview(contentStack)

        NSLayoutConstraint.activate([
            contentStack.leadingAnchor.constraint(equalTo: blurView.contentView.leadingAnchor, constant: 20),
            contentStack.trailingAnchor.constraint(equalTo: blurView.contentView.trailingAnchor, constant: -20),
            contentStack.topAnchor.constraint(equalTo: blurView.contentView.topAnchor, constant: 20),
            contentStack.bottomAnchor.constraint(equalTo: blurView.contentView.bottomAnchor, constant: -20)
        ])

        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleActionTap))
        addGestureRecognizer(tapGesture)
    }

    private func configure(with notification: InAppNotification) {
        titleLabel.text = notification.title
        messageLabel.text = notification.message

        if notification.deepLink == nil {
            actionButton.isHidden = true
            isActionAvailable = false
        } else {
            isActionAvailable = true
        }
    }

    @objc
    private func handleActionTap() {
        guard isActionAvailable else { return }
        onAction?()
    }

    @objc
    private func handleCloseTap() {
        onClose?()
    }
}

final class InAppNotificationBannerWindow {

    static let shared = InAppNotificationBannerWindow()

    private var bannerWindow: UIWindow?
    private var bannerView: InAppNotificationBannerView?
    private var topConstraint: NSLayoutConstraint?
    private var hideWorkItem: DispatchWorkItem?
    private var offscreenTopConstant: CGFloat = -200
    private var currentNotification: InAppNotification?
    private var hasTrackedDismiss = false

    private init() {}

    func present(notification: InAppNotification, deepLinkHandler: ((String) -> Void)?) {
        DispatchQueue.main.async {
            self.prepareForNewPresentation()

            let window = self.obtainWindow()
            guard let containerView = window.rootViewController?.view else { return }

            let bannerView = InAppNotificationBannerView(notification: notification)
            bannerView.translatesAutoresizingMaskIntoConstraints = false

            bannerView.onAction = { [weak self] in
                guard let self else { return }
                InAppNotificationLifecycleTracker.shared.track(event: .click, notification: notification)
                if let link = notification.deepLink {
                    if let url = URL(string: link) {
                        InAppNotificationLifecycleTracker.shared.track(event: .deepLink,
                                                                      notification: notification,
                                                                      metadata: ["deep_link_url": url.absoluteString])
                    }
                    deepLinkHandler?(link)
                }
                self.hide(animated: true, reason: .action)
            }

            bannerView.onClose = { [weak self] in
                self?.hide(animated: true, reason: .user)
            }

            containerView.addSubview(bannerView)

            let leading = bannerView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 16)
            let trailing = bannerView.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -16)
            let top = bannerView.topAnchor.constraint(equalTo: containerView.safeAreaLayoutGuide.topAnchor, constant: -200)

            NSLayoutConstraint.activate([
                leading,
                trailing,
                top
            ])

            containerView.layoutIfNeeded()
            let calculatedOffscreen = -(bannerView.frame.height + 40)
            self.offscreenTopConstant = calculatedOffscreen
            top.constant = calculatedOffscreen
            containerView.layoutIfNeeded()

            top.constant = 20
            UIView.animate(withDuration: 0.45,
                           delay: 0,
                           usingSpringWithDamping: 0.8,
                           initialSpringVelocity: 0.7,
                           options: [.curveEaseOut, .allowUserInteraction]) {
                containerView.layoutIfNeeded()
            }

            bannerView.alpha = 0
            UIView.animate(withDuration: 0.2, animations: {
                bannerView.alpha = 1
            }, completion: { _ in
                InAppNotificationLifecycleTracker.shared.track(event: .impression, notification: notification)
            })

            self.bannerView = bannerView
            self.topConstraint = top
            self.currentNotification = notification
            self.hasTrackedDismiss = false

            let workItem = DispatchWorkItem { [weak self] in
                self?.hide(animated: true, reason: .automatic)
            }
            self.hideWorkItem = workItem
            DispatchQueue.main.asyncAfter(deadline: .now() + 4, execute: workItem)
        }
    }

    private func prepareForNewPresentation() {
        hideWorkItem?.cancel()
        hideWorkItem = nil

        trackDismissIfNeeded(reason: .replaced)

        bannerView?.removeFromSuperview()
        bannerView = nil
        topConstraint = nil

        bannerWindow?.isHidden = true
        bannerWindow = nil
    }

    private func obtainWindow() -> UIWindow {
        if let window = bannerWindow {
            window.isHidden = false
            return window
        }

        let window: UIWindow
        if #available(iOS 13.0, *) {
            if let scene = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .first(where: { $0.activationState == .foregroundActive }) {
                window = UIWindow(windowScene: scene)
            } else {
                window = UIWindow(frame: UIScreen.main.bounds)
            }
        } else {
            window = UIWindow(frame: UIScreen.main.bounds)
        }

        window.backgroundColor = .clear
        window.windowLevel = .alert + 1
        let controller = UIViewController()
        controller.view.backgroundColor = .clear
        window.rootViewController = controller
        window.isHidden = false

        bannerWindow = window
        return window
    }

    func hide(animated: Bool, reason: InAppNotificationDismissReason = .unknown) {
        DispatchQueue.main.async {
            guard let containerView = self.bannerWindow?.rootViewController?.view,
                  let bannerView = self.bannerView,
                  let topConstraint = self.topConstraint else {
                self.cleanup()
                return
            }

            self.hideWorkItem?.cancel()
            self.trackDismissIfNeeded(reason: reason)

            let animations = {
                topConstraint.constant = self.offscreenTopConstant
                containerView.layoutIfNeeded()
                bannerView.alpha = 0
            }

            let completion: (Bool) -> Void = { _ in
                bannerView.removeFromSuperview()
                self.cleanup()
            }

            if animated {
                UIView.animate(withDuration: 0.25,
                               delay: 0,
                               options: [.curveEaseIn, .allowUserInteraction],
                               animations: animations,
                               completion: completion)
            } else {
                animations()
                completion(true)
            }
        }
    }

    private func cleanup() {
        bannerView = nil
        topConstraint = nil
        hideWorkItem = nil
        bannerWindow?.isHidden = true
        bannerWindow = nil
        currentNotification = nil
        hasTrackedDismiss = false
    }

    private func trackDismissIfNeeded(reason: InAppNotificationDismissReason) {
        guard !hasTrackedDismiss, let notification = currentNotification else { return }
        hasTrackedDismiss = true
        InAppNotificationLifecycleTracker.shared.track(event: .dismissed,
                                                       notification: notification,
                                                       metadata: ["dismiss_reason": reason.rawValue])
    }
}
