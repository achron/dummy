import UIKit

final class LeadgenInAppNotificationViewController: BaseInAppNotificationViewController, UITextFieldDelegate {

    private let containerView = UIView()
    private let titleLabel = UILabel()
    private let messageLabel = UILabel()
    private let nameField = UITextField()
    private let emailField = UITextField()
    private let submitButton = UIButton(type: .system)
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
        containerView.transform = CGAffineTransform(translationX: 0, y: view.bounds.height / 2)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        UIView.animate(withDuration: 0.3) {
            self.view.backgroundColor = UIColor.black.withAlphaComponent(0.45)
        }
        UIView.animate(withDuration: 0.5,
                       delay: 0,
                       usingSpringWithDamping: 0.85,
                       initialSpringVelocity: 0.6,
                       options: [.allowUserInteraction, .curveEaseOut]) {
            self.containerView.transform = .identity
        }
    }

    private func setupLayout() {
        view.backgroundColor = .clear

        containerView.translatesAutoresizingMaskIntoConstraints = false
        containerView.backgroundColor = .systemBackground
        containerView.layer.cornerRadius = 28
        containerView.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        view.addSubview(containerView)

        NSLayoutConstraint.activate([
            containerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            containerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            containerView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        titleLabel.font = UIFont.boldSystemFont(ofSize: 24)
        titleLabel.numberOfLines = 0

        messageLabel.font = UIFont.systemFont(ofSize: 17)
        messageLabel.numberOfLines = 0

        nameField.placeholder = NSLocalizedString("Имя", comment: "Leadgen name placeholder")
        nameField.borderStyle = .roundedRect
        nameField.delegate = self

        emailField.placeholder = NSLocalizedString("Email", comment: "Leadgen email placeholder")
        emailField.keyboardType = .emailAddress
        emailField.autocapitalizationType = .none
        emailField.borderStyle = .roundedRect
        emailField.delegate = self

        submitButton.setTitle(NSLocalizedString("Отправить", comment: "Leadgen submit"), for: .normal)
        submitButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 18)
        submitButton.tintColor = .white
        submitButton.backgroundColor = UIColor.systemGreen
        submitButton.layer.cornerRadius = 20
        submitButton.contentEdgeInsets = UIEdgeInsets(top: 14, left: 20, bottom: 14, right: 20)
        submitButton.addTarget(self, action: #selector(handleSubmit), for: .touchUpInside)

        if #available(iOS 13.0, *) {
            closeButton.setImage(UIImage(systemName: "chevron.down"), for: .normal)
            closeButton.tintColor = UIColor.secondaryLabel
        } else {
            closeButton.setTitle("Закрыть", for: .normal)
            closeButton.setTitleColor(.darkGray, for: .normal)
        }
        closeButton.addTarget(self, action: #selector(handleCloseTap), for: .touchUpInside)

        let fieldsStack = UIStackView(arrangedSubviews: [nameField, emailField])
        fieldsStack.axis = .vertical
        fieldsStack.spacing = 12

        let contentStack = UIStackView(arrangedSubviews: [titleLabel, messageLabel, fieldsStack, submitButton])
        contentStack.axis = .vertical
        contentStack.spacing = 20
        contentStack.translatesAutoresizingMaskIntoConstraints = false

        containerView.addSubview(contentStack)
        containerView.addSubview(closeButton)

        NSLayoutConstraint.activate([
            contentStack.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 24),
            contentStack.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -24),
            contentStack.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 32),
            contentStack.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -32),

            closeButton.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 12),
            closeButton.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -20)
        ])
    }

    private func configureContent() {
        titleLabel.text = notification.title
        messageLabel.text = notification.message
    }

    @objc
    private func handleSubmit() {
        view.endEditing(true)
        let metadata: [String: Any] = [
            "lead_name": nameField.text ?? "",
            "lead_email": emailField.text ?? ""
        ]
        handlePrimaryAction(metadata: metadata)
    }

    @objc
    private func handleCloseTap() {
        handleDismiss(reason: .user)
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField == nameField {
            emailField.becomeFirstResponder()
        } else {
            textField.resignFirstResponder()
        }
        return true
    }
}
