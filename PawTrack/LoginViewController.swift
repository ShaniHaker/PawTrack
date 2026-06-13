import UIKit

final class LoginViewController: UIViewController {
    private let emailField = PawTrackUI.roundedTextField("Email")
    private let passwordField = PawTrackUI.roundedTextField("Password", secure: true)
    private var didCheckExistingSession = false

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "PawTrack"
        view.backgroundColor = .systemBackground
        navigationItem.hidesBackButton = true
        buildLayout()
    }

    // Check a saved Firebase session once when the login screen appears.
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !didCheckExistingSession else { return }
        didCheckExistingSession = true
        validateCachedSessionIfNeeded()
    }

    // Set up the login screen UI.
    private func buildLayout() {
        let icon = PawTrackUI.pawImageView(size: 76)

        let titleLabel = UILabel()
        titleLabel.text = "PawTrack"
        titleLabel.font = .systemFont(ofSize: 36, weight: .bold)
        titleLabel.textColor = .label
        titleLabel.textAlignment = .center

        let subtitleLabel = UILabel()
        subtitleLabel.text = "Dog care, activity tracking, and profiles"
        subtitleLabel.font = .preferredFont(forTextStyle: .subheadline)
        subtitleLabel.textColor = .secondaryLabel
        subtitleLabel.textAlignment = .center
        subtitleLabel.numberOfLines = 0

        emailField.keyboardType = .emailAddress
        emailField.textContentType = .emailAddress
        passwordField.textContentType = .password

        let loginButton = PawTrackUI.primaryButton(title: "Login", symbol: "person.fill")
        loginButton.addTarget(self, action: #selector(login), for: .touchUpInside)

        let registerButton = PawTrackUI.secondaryButton(title: "Register", symbol: "person.badge.plus")
        registerButton.addTarget(self, action: #selector(openRegister), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [icon, titleLabel, subtitleLabel, emailField, passwordField, loginButton, registerButton])
        stack.axis = .vertical
        stack.spacing = 16
        stack.alignment = .fill
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 28),
            stack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -28),
            stack.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor),
            emailField.heightAnchor.constraint(equalToConstant: 48),
            passwordField.heightAnchor.constraint(equalToConstant: 48),
            loginButton.heightAnchor.constraint(equalToConstant: 48),
            registerButton.heightAnchor.constraint(equalToConstant: 48)
        ])
    }

    // Validate the cached user before skipping the login screen.
    private func validateCachedSessionIfNeeded() {
        guard AuthService.shared.isSignedIn else { return }
        AuthService.shared.validateCachedSession { [weak self] isValid in
            DispatchQueue.main.async {
                if isValid {
                    self?.showHome(animated: false)
                } else {
                    MockDataStore.shared.reset()
                }
            }
        }
    }

    // Sign in with Firebase Auth.
    @objc private func login() {
        let email = emailField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let password = passwordField.text ?? ""
        guard !email.isEmpty, !password.isEmpty else {
            showSimpleAlert(message: "Enter an email and password.")
            return
        }

        AuthService.shared.signIn(email: email, password: password) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success:
                    self?.showHome(animated: true)
                case .failure:
                    self?.showSimpleAlert(title: "Login Failed", message: "Email or password is incorrect.\nPlease make sure you already registered.")
                }
            }
        }
    }

    // Open the register screen.
    @objc private func openRegister() {
        navigationController?.pushViewController(RegisterViewController(), animated: true)
    }

    // Start user data listeners and show Home.
    private func showHome(animated: Bool) {
        MockDataStore.shared.startForCurrentUser()
        navigationController?.setViewControllers([HomeViewController()], animated: animated)
    }
}
