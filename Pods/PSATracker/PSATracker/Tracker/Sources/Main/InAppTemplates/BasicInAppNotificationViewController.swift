import UIKit

final class BasicInAppNotificationView: UIView {

    private let blurView: UIVisualEffectView
    private let titleLabel = UILabel()
    private let messageLabel = UILabel()
    private let actionButton = UIButton(type: .system)
    private let closeButton = UIButton(type: .system)

    var onPrimaryAction: (() -> Void)?
    var onClose: (() -> Void)?

    override init(frame: CGRect) {
        if #available(iOS 13.0, *) {
            blurView = UIVisualEffectView(effect: UIBlurEffect(style: .systemMaterialDark))
        } else {
            blurView = UIVisualEffectView(effect: UIBlurEffect(style: .dark))
        }
        super.init(frame: frame)
        setup()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setup() {
        backgroundColor = .clear

        blurView.translatesAutoresizingMaskIntoConstraints = false
        blurView.layer.cornerRadius = 20
        blurView.clipsToBounds = true
        addSubview(blurView)

        NSLayoutConstraint.activate([
            blurView.leadingAnchor.constraint(equalTo: leadingAnchor),
            blurView.trailingAnchor.constraint(equalTo: trailingAnchor),
            blurView.topAnchor.constraint(equalTo: topAnchor),
            blurView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        titleLabel.font = UIFont.preferredFont(forTextStyle: .headline)
        titleLabel.textColor = .white
        titleLabel.numberOfLines = 2

        messageLabel.font = UIFont.preferredFont(forTextStyle: .subheadline)
        messageLabel.textColor = .white
        messageLabel.numberOfLines = 3

        actionButton.setTitle(NSLocalizedString("Подробнее", comment: "InApp basic action"), for: .normal)
        actionButton.titleLabel?.font = UIFont.preferredFont(forTextStyle: .callout)
        actionButton.tintColor = .white
        actionButton.backgroundColor = UIColor.white.withAlphaComponent(0.15)
        actionButton.layer.cornerRadius = 12
        actionButton.contentEdgeInsets = UIEdgeInsets(top: 10, left: 16, bottom: 10, right: 16)
        actionButton.addTarget(self, action: #selector(handlePrimaryTap), for: .touchUpInside)

        if #available(iOS 13.0, *) {
            closeButton.setImage(UIImage(systemName: "xmark"), for: .normal)
        } else {
            closeButton.setTitle("×", for: .normal)
        }
        closeButton.tintColor = .white
        closeButton.addTarget(self, action: #selector(handleCloseTap), for: .touchUpInside)

        let headerStack = UIStackView(arrangedSubviews: [titleLabel, closeButton])
        headerStack.axis = .horizontal
        headerStack.alignment = .top
        headerStack.spacing = 12

        let stack = UIStackView(arrangedSubviews: [headerStack, messageLabel, actionButton])
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false

        blurView.contentView.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: blurView.contentView.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: blurView.contentView.trailingAnchor, constant: -20),
            stack.topAnchor.constraint(equalTo: blurView.contentView.topAnchor, constant: 20),
            stack.bottomAnchor.constraint(equalTo: blurView.contentView.bottomAnchor, constant: -20)
        ])
    }

    func configure(with notification: InAppNotification) {
        titleLabel.text = notification.title
        messageLabel.text = notification.message
        actionButton.isHidden = notification.deepLink == nil
    }

    @objc
    private func handlePrimaryTap() {
        onPrimaryAction?()
    }

    @objc
    private func handleCloseTap() {
        onClose?()
    }
}

final class BasicInAppNotificationViewController: BaseInAppNotificationViewController {

    private let contentView = BasicInAppNotificationView()
    private var topConstraint: NSLayoutConstraint?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear

        contentView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(contentView)

        let topConstraint = contentView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: -200)
        NSLayoutConstraint.activate([
            contentView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            contentView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            topConstraint
        ])
        self.topConstraint = topConstraint

        contentView.configure(with: notification)
        contentView.onPrimaryAction = { [weak self] in
            self?.handlePrimaryAction()
        }
        contentView.onClose = { [weak self] in
            self?.handleDismiss(reason: .user)
        }

        configureBackgroundDismissGesture(on: view, ignoringTouchesIn: contentView)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        view.layoutIfNeeded()
        topConstraint?.constant = -contentView.frame.height - 60
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        animateEntrance()
    }

    private func animateEntrance() {
        guard let topConstraint else { return }
        topConstraint.constant = 24
        UIView.animate(withDuration: 0.6,
                       delay: 0,
                       usingSpringWithDamping: 0.8,
                       initialSpringVelocity: 0.7,
                       options: [.curveEaseOut, .allowUserInteraction]) {
            self.view.layoutIfNeeded()
        }
        contentView.alpha = 0
        UIView.animate(withDuration: 0.25) {
            self.contentView.alpha = 1
        }
    }
}
