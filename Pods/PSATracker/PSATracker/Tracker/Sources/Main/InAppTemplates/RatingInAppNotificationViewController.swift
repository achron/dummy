import UIKit

final class RatingInAppNotificationViewController: BaseInAppNotificationViewController {

    private let containerView = UIView()
    private let titleLabel = UILabel()
    private let messageLabel = UILabel()
    private let starsStackView = UIStackView()
    private let submitButton = UIButton(type: .system)
    private let closeButton = UIButton(type: .system)

    private var selectedRating: Int = 0 {
        didSet { updateStarsAppearance() }
    }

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
        containerView.transform = CGAffineTransform(translationX: 0, y: 40)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        UIView.animate(withDuration: 0.25) {
            self.view.backgroundColor = UIColor.black.withAlphaComponent(0.5)
        }
        UIView.animate(withDuration: 0.45,
                       delay: 0,
                       usingSpringWithDamping: 0.85,
                       initialSpringVelocity: 0.6,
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
            containerView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32),
            containerView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32)
        ])

        titleLabel.font = UIFont.boldSystemFont(ofSize: 24)
        titleLabel.numberOfLines = 0
        titleLabel.textAlignment = .center

        messageLabel.font = UIFont.systemFont(ofSize: 16)
        messageLabel.numberOfLines = 0
        messageLabel.textAlignment = .center

        starsStackView.axis = .horizontal
        starsStackView.spacing = 12
        starsStackView.distribution = .fillEqually

        submitButton.setTitle(NSLocalizedString("Оценить", comment: "Rating submit"), for: .normal)
        submitButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 18)
        submitButton.tintColor = .white
        submitButton.backgroundColor = UIColor.systemOrange
        submitButton.layer.cornerRadius = 16
        submitButton.contentEdgeInsets = UIEdgeInsets(top: 12, left: 24, bottom: 12, right: 24)
        submitButton.addTarget(self, action: #selector(handleSubmit), for: .touchUpInside)

        if #available(iOS 13.0, *) {
            closeButton.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
            closeButton.tintColor = UIColor.secondaryLabel
        } else {
            closeButton.setTitle("×", for: .normal)
            closeButton.setTitleColor(.darkGray, for: .normal)
        }
        closeButton.addTarget(self, action: #selector(handleCloseTap), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [titleLabel, messageLabel, starsStackView, submitButton])
        stack.axis = .vertical
        stack.spacing = 20
        stack.translatesAutoresizingMaskIntoConstraints = false

        containerView.addSubview(stack)
        containerView.addSubview(closeButton)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -24),
            stack.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 36),
            stack.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -32),

            closeButton.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 12),
            closeButton.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -12)
        ])

        for index in 1...5 {
            let button = UIButton(type: .system)
            button.tag = index
            if #available(iOS 13.0, *) {
                button.setImage(UIImage(systemName: "star"), for: .normal)
                button.setImage(UIImage(systemName: "star.fill"), for: .selected)
            } else {
                button.setTitle("☆", for: .normal)
                button.setTitle("★", for: .selected)
            }
            button.tintColor = UIColor.systemYellow
            button.titleLabel?.font = UIFont.systemFont(ofSize: 30)
            button.addTarget(self, action: #selector(handleStarTap(_:)), for: .touchUpInside)
            starsStackView.addArrangedSubview(button)
        }

        updateStarsAppearance()
    }

    private func configureContent() {
        titleLabel.text = notification.title
        messageLabel.text = notification.message
    }

    private func updateStarsAppearance() {
        for case let button as UIButton in starsStackView.arrangedSubviews {
            button.isSelected = button.tag <= selectedRating
            if #available(iOS 13.0, *) { continue }
            button.setTitle(button.isSelected ? "★" : "☆", for: .normal)
        }
    }

    @objc
    private func handleStarTap(_ sender: UIButton) {
        selectedRating = sender.tag
    }

    @objc
    private func handleSubmit() {
        guard selectedRating > 0 else { return }
        let metadata: [String: Any] = ["rating": selectedRating]
        handlePrimaryAction(metadata: metadata)
    }

    @objc
    private func handleCloseTap() {
        handleDismiss(reason: .user)
    }
}
