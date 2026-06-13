import UIKit

final class SettingsViewController: UIViewController {
    private let darkPreviewSwitch = UISwitch()

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Settings"
        view.backgroundColor = .systemBackground
        buildLayout()
        loadSavedAppearance()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadSavedAppearance()
    }

    // Set up the settings screen UI.
    private func buildLayout() {
        let titleLabel = UILabel()
        titleLabel.text = "PawTrack"
        titleLabel.font = .systemFont(ofSize: 30, weight: .bold)
        titleLabel.textColor = .label

        let explanation = UILabel()
        explanation.text = "PawTrack uses system colors, so it follows Light Mode and Dark Mode automatically. Use the preview toggle to inspect the dark appearance."
        explanation.font = .preferredFont(forTextStyle: .body)
        explanation.textColor = .secondaryLabel
        explanation.numberOfLines = 0


        let switchLabel = UILabel()
        switchLabel.text = "Dark Mode Preview"
        switchLabel.font = .preferredFont(forTextStyle: .body)
        switchLabel.textColor = .label

        darkPreviewSwitch.addTarget(self, action: #selector(togglePreview), for: .valueChanged)
        let switchRow = UIStackView(arrangedSubviews: [switchLabel, darkPreviewSwitch])
        switchRow.axis = .horizontal
        switchRow.alignment = .center
        switchRow.distribution = .equalSpacing

        let logoutButton = PawTrackUI.secondaryButton(title: "Logout", symbol: "rectangle.portrait.and.arrow.right")
        styleDestructiveSettingsButton(logoutButton)
        logoutButton.addTarget(self, action: #selector(logout), for: .touchUpInside)

        let deleteAccountButton = PawTrackUI.secondaryButton(title: "Delete Account", symbol: "trash.fill")
        styleDestructiveSettingsButton(deleteAccountButton)
        deleteAccountButton.addTarget(self, action: #selector(confirmDeleteAccount), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [titleLabel, explanation, switchRow, logoutButton, deleteAccountButton])
        stack.axis = .vertical
        stack.spacing = 18
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 18),
            stack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -18),
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 22),
            logoutButton.heightAnchor.constraint(equalToConstant: 48),
            deleteAccountButton.heightAnchor.constraint(equalToConstant: 48)
        ])
    }

    private func styleDestructiveSettingsButton(_ button: UIButton) {
        var configuration = button.configuration

        configuration?.baseForegroundColor = .systemRed

        configuration?.baseBackgroundColor = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor.systemGray3
                : UIColor.systemBlue
        }

        button.configuration = configuration
    }

    private func makePreviewLabel(_ text: String, style: UIFont.TextStyle, color: UIColor) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .preferredFont(forTextStyle: style)
        label.textColor = color
        label.numberOfLines = 0
        return label
    }

    // Load the saved Dark Mode switch state.
    private func loadSavedAppearance() {
        darkPreviewSwitch.isOn = UserDefaults.standard.bool(forKey: PawTrackUI.darkModeEnabledKey)
        PawTrackUI.applySavedAppearance(to: view.window)
    }

    // Save and apply the selected app appearance.
    @objc private func togglePreview() {
        UserDefaults.standard.set(darkPreviewSwitch.isOn, forKey: PawTrackUI.darkModeEnabledKey)
        PawTrackUI.applySavedAppearance(to: view.window)
    }

    // Sign out and return to the login screen.
    @objc private func logout() {
        do {
            try AuthService.shared.signOut()
            MockDataStore.shared.reset()
            PawTrackUI.applySavedAppearance(to: view.window)
            navigationController?.setViewControllers([LoginViewController()], animated: true)
        } catch {
            showSimpleAlert(title: "Logout Failed", message: error.localizedDescription)
        }
    }

    // Ask the user before deleting the account.
    @objc private func confirmDeleteAccount() {
        let alert = UIAlertController(
            title: "Delete Account?",
            message: "This will permanently delete your account, dogs, activities, and daily status data. This action cannot be undone.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { [weak self] _ in
            self?.deleteAccount()
        })
        present(alert, animated: true)
    }

    // Delete the current user's data and Firebase Auth account.
    private func deleteAccount() {
        guard let userId = AuthService.shared.currentUserId else {
            MockDataStore.shared.reset()
            showLoginAsRoot()
            return
        }

        let localImagePaths = MockDataStore.shared.dogs.compactMap(\.localImagePath)

        // Delete Firestore data first.
        FirestoreService.shared.deleteUserData(userId: userId) { [weak self] error in
            if error != nil {
                self?.showSimpleAlert(title: "Delete Account Failed", message: "Please try again.")
                return
            }

            // Delete Realtime Database daily status data.
            RealtimeStatusService.shared.removeUserStatus(userId: userId) { error in
                if error != nil {
                    self?.showSimpleAlert(title: "Delete Account Failed", message: "Please try again.")
                    return
                }

                localImagePaths.forEach { LocalImageStorageService.shared.deleteImage(path: $0) }

                // Delete the Firebase Auth user last.
                AuthService.shared.deleteCurrentAccount { result in
                    DispatchQueue.main.async {
                        switch result {
                        case .success:
                            try? AuthService.shared.signOut()
                            MockDataStore.shared.reset()
                            self?.showLoginAsRoot()
                        case .failure(.requiresRecentLogin):
                            self?.showSimpleAlert(
                                title: "Delete Account Failed",
                                message: "For security, please log out and log in again before deleting your account."
                            )
                        case .failure:
                            self?.showSimpleAlert(title: "Delete Account Failed", message: "Please try again.")
                        }
                    }
                }
            }
        }
    }

    // Replace the current screen stack with Login only.
    private func showLoginAsRoot() {
        PawTrackUI.applySavedAppearance(to: view.window)
        guard let window = view.window else {
            navigationController?.setViewControllers([LoginViewController()], animated: true)
            return
        }

        window.rootViewController = UINavigationController(rootViewController: LoginViewController())
        window.makeKeyAndVisible()
    }
}
