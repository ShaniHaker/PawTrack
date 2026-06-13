import UIKit

final class DogProfilesViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    private let store = MockDataStore.shared
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)

    // Set up the dog profiles list.
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Dog Profiles"
        view.backgroundColor = .systemBackground
        tableView.dataSource = self
        tableView.delegate = self
        tableView.backgroundColor = .systemBackground
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "DogCell")
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        updateEmptyState()
        NotificationCenter.default.addObserver(self, selector: #selector(reloadData), name: .pawTrackDataDidChange, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(showDataError), name: .pawTrackDataError, object: nil)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // Reload the dog profile list and empty state.
    @objc private func reloadData() {
        tableView.reloadData()
        updateEmptyState()
    }

    // Show database errors from the shared store.
    @objc private func showDataError(_ notification: Notification) {
        guard let error = notification.object as? Error, presentedViewController == nil else { return }
        showSimpleAlert(title: "Database Error", message: error.localizedDescription)
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        store.dogs.count
    }

    // Show one dog profile row.
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let dog = store.dogs[indexPath.row]
        let cell = tableView.dequeueReusableCell(withIdentifier: "DogCell", for: indexPath)
        var content = UIListContentConfiguration.subtitleCell()
        content.image = store.dogPhoto(for: dog.id) ?? UIImage(systemName: "pawprint.circle.fill")
        content.imageProperties.maximumSize = CGSize(width: 46, height: 46)
        content.imageProperties.cornerRadius = 23
        content.text = dog.name
        content.secondaryText = "Age: \(dog.age)  Weight: \(dog.weight)\n\(dog.notes)"
        content.textProperties.color = .label
        content.secondaryTextProperties.color = .secondaryLabel
        cell.contentConfiguration = content
        cell.accessoryType = .disclosureIndicator
        cell.backgroundColor = .secondarySystemGroupedBackground
        return cell
    }

    // Open the edit screen for the selected dog.
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        navigationController?.pushViewController(EditDogProfileViewController(dog: store.dogs[indexPath.row]), animated: true)
    }

    // Show an empty message when there are no dog profiles yet.
    private func updateEmptyState() {
        tableView.backgroundView = store.dogs.isEmpty
            ? makeEmptyStateView(
                symbolName: "pawprint.circle",
                title: "No dogs yet",
                subtitle: "Go back to Home and add your first dog profile."
            )
            : nil
    }

    // Make the centered empty-state view.
    private func makeEmptyStateView(symbolName: String, title: String, subtitle: String) -> UIView {
        let imageView = UIImageView(image: UIImage(systemName: symbolName))
        imageView.tintColor = .secondaryLabel
        imageView.contentMode = .scaleAspectFit

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = .preferredFont(forTextStyle: .title3)
        titleLabel.textColor = .label
        titleLabel.textAlignment = .center

        let subtitleLabel = UILabel()
        subtitleLabel.text = subtitle
        subtitleLabel.font = .preferredFont(forTextStyle: .body)
        subtitleLabel.textColor = .secondaryLabel
        subtitleLabel.textAlignment = .center
        subtitleLabel.numberOfLines = 0

        let stack = UIStackView(arrangedSubviews: [imageView, titleLabel, subtitleLabel])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false

        let container = UIView()
        container.addSubview(stack)
        NSLayoutConstraint.activate([
            imageView.widthAnchor.constraint(equalToConstant: 48),
            imageView.heightAnchor.constraint(equalToConstant: 48),
            stack.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: container.leadingAnchor, constant: 32),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor, constant: -32)
        ])
        return container
    }
}
