import UIKit

final class RegisterViewController: UIViewController {
    private let emailField = PawTrackUI.roundedTextField("Email")
    private let passwordField = PawTrackUI.roundedTextField("Password", secure: true)
    private let confirmPasswordField = PawTrackUI.roundedTextField("Confirm password", secure: true)

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Register"
        view.backgroundColor = .systemBackground
        buildLayout()
    }

    // Set up the register screen UI.
    private func buildLayout() {
        emailField.keyboardType = .emailAddress
        emailField.textContentType = .emailAddress
        passwordField.textContentType = .newPassword
        confirmPasswordField.textContentType = .newPassword

        let icon = PawTrackUI.pawImageView(size: 70)

        let titleLabel = UILabel()
        titleLabel.text = "Create Account"
        titleLabel.font = .systemFont(ofSize: 30, weight: .bold)
        titleLabel.textColor = .label
        titleLabel.textAlignment = .center

        let registerButton = PawTrackUI.primaryButton(title: "Register", symbol: "person.badge.plus")
        registerButton.addTarget(self, action: #selector(register), for: .touchUpInside)

        let backButton = PawTrackUI.secondaryButton(title: "Back to Login", symbol: "chevron.left")
        backButton.addTarget(self, action: #selector(backToLogin), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [icon, titleLabel, emailField, passwordField, confirmPasswordField, registerButton, backButton])
        stack.axis = .vertical
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 28),
            stack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -28),
            stack.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor),
            emailField.heightAnchor.constraint(equalToConstant: 48),
            passwordField.heightAnchor.constraint(equalToConstant: 48),
            confirmPasswordField.heightAnchor.constraint(equalToConstant: 48),
            registerButton.heightAnchor.constraint(equalToConstant: 48),
            backButton.heightAnchor.constraint(equalToConstant: 48)
        ])
    }

    // Create the account with Firebase Auth.
    @objc private func register() {
        let email = emailField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let password = passwordField.text ?? ""
        let confirmPassword = confirmPasswordField.text ?? ""

        guard !email.isEmpty, !password.isEmpty else {
            showSimpleAlert(message: "Enter an email and password.")
            return
        }

        // Only continue if both password fields match.
        guard password == confirmPassword else {
            showSimpleAlert(title: "Registration Failed", message: "Passwords do not match.")
            return
        }

        AuthService.shared.register(email: email, password: password) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success:
                    MockDataStore.shared.startForCurrentUser()
                    self?.navigationController?.setViewControllers([HomeViewController()], animated: true)
                case .failure(let error):
                    self?.showSimpleAlert(title: "Registration Failed", message: error.localizedDescription)
                }
            }
        }
    }

    // Return to the login screen.
    @objc private func backToLogin() {
        navigationController?.popViewController(animated: true)
    }
}
