import UIKit

// Shared UI helpers used across the app.
enum PawTrackUI {
    static let darkModeEnabledKey = "pawTrackDarkModeEnabled"

    static let dateTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    // Set up navigation bar colors for Light Mode and Dark Mode.
    static func configureNavigationBar() {
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = .systemBackground
        appearance.titleTextAttributes = [.foregroundColor: UIColor.label]
        appearance.largeTitleTextAttributes = [.foregroundColor: UIColor.label]

        UINavigationBar.appearance().standardAppearance = appearance
        UINavigationBar.appearance().scrollEdgeAppearance = appearance
        UINavigationBar.appearance().compactAppearance = appearance
        UINavigationBar.appearance().tintColor = .systemBlue
    }

    // Apply the saved Light Mode or Dark Mode choice.
    static func applySavedAppearance(to window: UIWindow?) {
        let darkModeEnabled = UserDefaults.standard.bool(forKey: darkModeEnabledKey)
        window?.overrideUserInterfaceStyle = darkModeEnabled ? .dark : .light
    }

    // Create a text field with the same style across screens.
    static func roundedTextField(_ placeholder: String, secure: Bool = false) -> UITextField {
        let textField = UITextField()
        textField.placeholder = placeholder
        textField.isSecureTextEntry = secure
        textField.borderStyle = .roundedRect
        textField.backgroundColor = .secondarySystemBackground
        textField.textColor = .label
        textField.autocorrectionType = .no
        textField.translatesAutoresizingMaskIntoConstraints = false
        return textField
    }

    // Create the main filled button style.
    static func primaryButton(title: String, symbol: String? = nil) -> UIButton {
        var configuration = UIButton.Configuration.filled()
        configuration.title = title
        configuration.image = symbol.flatMap { UIImage(systemName: $0) }
        configuration.imagePadding = 8
        configuration.cornerStyle = .medium
        let button = UIButton(configuration: configuration)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }

    // Create the secondary tinted button style.
    static func secondaryButton(title: String, symbol: String? = nil) -> UIButton {
        var configuration = UIButton.Configuration.tinted()
        configuration.title = title
        configuration.image = symbol.flatMap { UIImage(systemName: $0) }
        configuration.imagePadding = 8
        configuration.cornerStyle = .medium
        let button = UIButton(configuration: configuration)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }

    // Create a rounded card background.
    static func cardView() -> UIView {
        let view = UIView()
        view.backgroundColor = .secondarySystemBackground
        view.layer.cornerRadius = 14
        view.layer.cornerCurve = .continuous
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }

    // Create the default paw placeholder image.
    static func pawImageView(size: CGFloat = 54) -> UIImageView {
        let imageView = UIImageView(image: UIImage(systemName: "pawprint.circle.fill"))
        imageView.tintColor = .systemBlue
        imageView.contentMode = .scaleAspectFit
        imageView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            imageView.widthAnchor.constraint(equalToConstant: size),
            imageView.heightAnchor.constraint(equalToConstant: size)
        ])
        return imageView
    }

    // Create a dog photo view or show the placeholder if there is no photo.
    static func dogImageView(image: UIImage?, size: CGFloat = 74) -> UIImageView {
        let imageView = UIImageView(image: image ?? UIImage(systemName: "pawprint.circle.fill"))
        imageView.tintColor = image == nil ? .systemBlue : nil
        imageView.backgroundColor = .tertiarySystemBackground
        imageView.contentMode = image == nil ? .scaleAspectFit : .scaleAspectFill
        imageView.layer.cornerRadius = size / 2
        imageView.layer.cornerCurve = .continuous
        imageView.clipsToBounds = true
        imageView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            imageView.widthAnchor.constraint(equalToConstant: size),
            imageView.heightAnchor.constraint(equalToConstant: size)
        ])
        return imageView
    }
}

extension UIViewController {
    // Show a simple alert message.
    func showSimpleAlert(title: String = "PawTrack", message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}
