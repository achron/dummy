import UIKit

final class InterstitialInAppNotificationViewController: BaseInAppNotificationViewController {

    private let containerView = UIView()
    private let imageView = UIImageView()
    private let titleLabel = UILabel()
    private let messageLabel = UILabel()
    private let actionButton = UIButton(type: .system)
    private let closeButton = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()
        setupLayout()
        configureContent()
        configureBackgroundDismissGesture(on: view, ignoringTouchesIn: containerView)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        containerView.transform = CGAffineTransform(scaleX: 0.8, y: 0.8)
        view.backgroundColor = UIColor.black.withAlphaComponent(0)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        UIView.animate(withDuration: 0.25) {
            self.view.backgroundColor = UIColor.black.withAlphaComponent(0.65)
        }
        UIView.animate(withDuration: 0.6,
                       delay: 0,
                       usingSpringWithDamping: 0.75,
                       initialSpringVelocity: 0.8,
                       options: [.allowUserInteraction, .curveEaseOut]) {
            self.containerView.transform = .identity
        }
    }

    private func setupLayout() {
        view.backgroundColor = .clear

        containerView.translatesAutoresizingMaskIntoConstraints = false
        containerView.backgroundColor = .systemBackground
        containerView.layer.cornerRadius = 24
        containerView.layer.shadowColor = UIColor.black.cgColor
        containerView.layer.shadowOpacity = 0.2
        containerView.layer.shadowRadius = 20
        containerView.layer.shadowOffset = CGSize(width: 0, height: 12)
        view.addSubview(containerView)

        NSLayoutConstraint.activate([
            containerView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            containerView.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            containerView.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 24),
            containerView.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -24)
        ])

        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.layer.cornerRadius = 16

        titleLabel.font = UIFont.boldSystemFont(ofSize: 22)
        titleLabel.numberOfLines = 0
        titleLabel.textAlignment = .center

        messageLabel.font = UIFont.systemFont(ofSize: 17)
        messageLabel.numberOfLines = 0
        messageLabel.textAlignment = .center

        actionButton.setTitle(NSLocalizedString("Продолжить", comment: "InApp interstitial action"), for: .normal)
        actionButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 18)
        actionButton.tintColor = .white
        actionButton.backgroundColor = UIColor.systemBlue
        actionButton.layer.cornerRadius = 18
        actionButton.contentEdgeInsets = UIEdgeInsets(top: 14, left: 24, bottom: 14, right: 24)
        actionButton.addTarget(self, action: #selector(handlePrimaryTap), for: .touchUpInside)

        if #available(iOS 13.0, *) {
            closeButton.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
            closeButton.tintColor = UIColor.secondaryLabel
        } else {
            closeButton.setTitle("×", for: .normal)
            closeButton.setTitleColor(.darkGray, for: .normal)
        }
        closeButton.addTarget(self, action: #selector(handleCloseTap), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [imageView, titleLabel, messageLabel, actionButton])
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
            closeButton.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -12),
            closeButton.widthAnchor.constraint(equalToConstant: 36),
            closeButton.heightAnchor.constraint(equalTo: closeButton.widthAnchor)
        ])

        imageView.heightAnchor.constraint(equalToConstant: 180).isActive = true
    }

    private func configureContent() {
        titleLabel.text = notification.title
        messageLabel.text = notification.message
        actionButton.isHidden = notification.deepLink == nil
        loadImage(from: notification.imageUrl, into: imageView)
    }

    @objc
    private func handlePrimaryTap() {
        handlePrimaryAction()
    }

    @objc
    private func handleCloseTap() {
        handleDismiss(reason: .user)
    }
}
