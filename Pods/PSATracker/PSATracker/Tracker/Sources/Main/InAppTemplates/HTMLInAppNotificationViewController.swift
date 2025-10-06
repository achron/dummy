import UIKit
import WebKit

final class HTMLInAppNotificationViewController: BaseInAppNotificationViewController, WKNavigationDelegate {

    private let containerView = UIView()
    private let titleLabel = UILabel()
    private let webView = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())
    private let closeButton = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()
        setupLayout()
        configureContent()
        configureBackgroundDismissGesture(on: view, ignoringTouchesIn: containerView)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        view.backgroundColor = UIColor.black.withAlphaComponent(0)
        containerView.alpha = 0
        containerView.transform = CGAffineTransform(scaleX: 0.9, y: 0.9)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        UIView.animate(withDuration: 0.3) {
            self.view.backgroundColor = UIColor.black.withAlphaComponent(0.55)
        }
        UIView.animate(withDuration: 0.45,
                       delay: 0,
                       usingSpringWithDamping: 0.85,
                       initialSpringVelocity: 0.7,
                       options: [.allowUserInteraction, .curveEaseOut]) {
            self.containerView.alpha = 1
            self.containerView.transform = .identity
        }
    }

    private func setupLayout() {
        view.backgroundColor = .clear

        containerView.translatesAutoresizingMaskIntoConstraints = false
        containerView.backgroundColor = .systemBackground
        containerView.layer.cornerRadius = 24
        containerView.layer.cornerCurve = .continuous
        view.addSubview(containerView)

        NSLayoutConstraint.activate([
            containerView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            containerView.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            containerView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            containerView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            containerView.heightAnchor.constraint(equalTo: view.heightAnchor, multiplier: 0.75)
        ])

        titleLabel.font = UIFont.preferredFont(forTextStyle: .headline)
        titleLabel.numberOfLines = 0
        titleLabel.textAlignment = .center

        webView.translatesAutoresizingMaskIntoConstraints = false
        webView.navigationDelegate = self
        webView.backgroundColor = .clear
        webView.isOpaque = false

        if #available(iOS 13.0, *) {
            closeButton.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
            closeButton.tintColor = UIColor.secondaryLabel
        } else {
            closeButton.setTitle("Закрыть", for: .normal)
            closeButton.setTitleColor(.darkGray, for: .normal)
        }
        closeButton.addTarget(self, action: #selector(handleCloseTap), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [titleLabel, webView])
        stack.axis = .vertical
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false

        containerView.addSubview(stack)
        containerView.addSubview(closeButton)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -24),
            stack.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 32),
            stack.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -32),

            closeButton.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 12),
            closeButton.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -12)
        ])
    }

    private func configureContent() {
        titleLabel.text = notification.title
        if let data = notification.message.data(using: .utf8) {
            webView.load(data,
                         mimeType: "text/html",
                         characterEncodingName: "utf-8",
                         baseURL: URL(string: "https://pdev.proemsportsanalytics.com") ?? URL(fileURLWithPath: "/"))
        } else {
            webView.loadHTMLString(notification.message, baseURL: nil)
        }
    }

    @objc
    private func handleCloseTap() {
        handleDismiss(reason: .user)
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if navigationAction.navigationType == .linkActivated,
           let url = navigationAction.request.url {
            InAppNotificationLifecycleTracker.shared.track(event: .click, notification: notification)
            InAppNotificationLifecycleTracker.shared.track(event: .deepLink,
                                                           notification: notification,
                                                           metadata: ["deep_link_url": url.absoluteString])
            deepLinkAction?(url.absoluteString)
            handleDismiss(reason: .action)
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }
}
