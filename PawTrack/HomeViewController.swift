import UIKit

final class HomeViewController: UIViewController {
    private let store = MockDataStore.shared
    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    private let emptyStateLabel = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Home"
        view.backgroundColor = .systemBackground
        navigationItem.largeTitleDisplayMode = .always
        navigationItem.rightBarButtonItem = UIBarButtonItem(image: UIImage(systemName: "plus"), style: .plain, target: self, action: #selector(addDog))
        buildLayout()
        store.startForCurrentUser()
        reloadDogs()
        NotificationCenter.default.addObserver(self, selector: #selector(reloadDogs), name: .pawTrackDataDidChange, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(showDataError), name: .pawTrackDataError, object: nil)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // Set up the Home screen scroll layout.
    private func buildLayout() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        contentStack.axis = .vertical
        contentStack.spacing = 16
        contentStack.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(scrollView)
        scrollView.addSubview(contentStack)

        NSLayoutConstraint.activate([
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 16),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -16),
            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 16),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -24),
            contentStack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -32)
        ])
    }

    // Reload dog cards and the empty message.
    @objc private func reloadDogs() {
        contentStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        contentStack.addArrangedSubview(makeNavigationGrid())

        let addButton = PawTrackUI.primaryButton(title: "Add Dog", symbol: "plus.circle.fill")
        addButton.addTarget(self, action: #selector(addDog), for: .touchUpInside)
        contentStack.addArrangedSubview(addButton)
        addButton.heightAnchor.constraint(equalToConstant: 48).isActive = true

        if store.dogs.isEmpty {
            contentStack.addArrangedSubview(makeEmptyState())
            return
        }

        for dog in store.dogs {
            contentStack.addArrangedSubview(makeDogCard(dog))
        }
    }

    // Show database errors from the shared store.
    @objc private func showDataError(_ notification: Notification) {
        guard let error = notification.object as? Error, presentedViewController == nil else { return }
        showSimpleAlert(title: "Database Error", message: error.localizedDescription)
    }

    // Make the main navigation buttons.
    private func makeNavigationGrid() -> UIStackView {
        let firstRow = UIStackView(arrangedSubviews: [
            menuButton(title: "Manage", symbol: "plus.app.fill", action: #selector(openManageActivities)),
            menuButton(title: "History", symbol: "clock.arrow.circlepath", action: #selector(openHistory))
        ])
        let secondRow = UIStackView(arrangedSubviews: [
            menuButton(title: "Profiles", symbol: "pawprint.fill", action: #selector(openProfiles)),
            menuButton(title: "Settings", symbol: "gearshape.fill", action: #selector(openSettings))
        ])
        [firstRow, secondRow].forEach {
            $0.axis = .horizontal
            $0.spacing = 12
            $0.distribution = .fillEqually
        }
        let stack = UIStackView(arrangedSubviews: [firstRow, secondRow])
        stack.axis = .vertical
        stack.spacing = 12
        return stack
    }

    // Make one Home navigation button.
    private func menuButton(title: String, symbol: String, action: Selector) -> UIButton {
        let button = PawTrackUI.secondaryButton(title: title, symbol: symbol)
        button.addTarget(self, action: action, for: .touchUpInside)
        button.heightAnchor.constraint(equalToConstant: 44).isActive = true
        return button
    }

    // Build one dog card with today's activity count.
    private func makeDogCard(_ dog: Dog) -> UIView {
        let card = PawTrackUI.cardView()
        let imageView = PawTrackUI.dogImageView(image: store.dogPhoto(for: dog.id), size: 58)

        let nameLabel = UILabel()
        nameLabel.text = dog.name
        nameLabel.font = .preferredFont(forTextStyle: .headline)
        nameLabel.textColor = .label

        let detailLabel = UILabel()
        detailLabel.text = "Age: \(dog.age)   Weight: \(dog.weight)"
        detailLabel.font = .preferredFont(forTextStyle: .subheadline)
        detailLabel.textColor = .secondaryLabel
        detailLabel.numberOfLines = 0

        let notesLabel = UILabel()
        notesLabel.text = dog.notes.isEmpty ? "No notes" : dog.notes
        notesLabel.font = .preferredFont(forTextStyle: .footnote)
        notesLabel.textColor = .secondaryLabel
        notesLabel.numberOfLines = 2

        let statusLabel = UILabel()
        let count = store.todayActivityCount(for: dog.id)
        statusLabel.text = count == 0 ? "No activities today" : "\(count) activities today"
        statusLabel.font = .preferredFont(forTextStyle: .subheadline)
        statusLabel.textColor = count == 0 ? .secondaryLabel : .systemGreen

        let deleteButton = UIButton(type: .system)
        deleteButton.setImage(UIImage(systemName: "trash"), for: .normal)
        deleteButton.tintColor = .systemRed
        deleteButton.addAction(UIAction { [weak self] _ in self?.store.deleteDog(id: dog.id) }, for: .touchUpInside)

        let textStack = UIStackView(arrangedSubviews: [nameLabel, detailLabel, notesLabel, statusLabel])
        textStack.axis = .vertical
        textStack.spacing = 5

        let topStack = UIStackView(arrangedSubviews: [imageView, textStack, deleteButton])
        topStack.axis = .horizontal
        topStack.spacing = 12
        topStack.alignment = .center
        topStack.translatesAutoresizingMaskIntoConstraints = false

        card.addSubview(topStack)
        NSLayoutConstraint.activate([
            deleteButton.widthAnchor.constraint(equalToConstant: 34),
            topStack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
            topStack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),
            topStack.topAnchor.constraint(equalTo: card.topAnchor, constant: 14),
            topStack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -14)
        ])
        return card
    }

    // Show an empty message when there are no dogs yet.
    private func makeEmptyState() -> UIView {
        let card = PawTrackUI.cardView()
        let title = UILabel()
        title.text = "No dogs yet"
        title.font = .preferredFont(forTextStyle: .headline)
        title.textAlignment = .center
        title.textColor = .label

        let subtitle = UILabel()
        subtitle.text = "Add your first dog"
        subtitle.font = .preferredFont(forTextStyle: .subheadline)
        subtitle.textAlignment = .center
        subtitle.textColor = .secondaryLabel

        let stack = UIStackView(arrangedSubviews: [PawTrackUI.pawImageView(size: 58), title, subtitle])
        stack.axis = .vertical
        stack.spacing = 10
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -20),
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 28),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -28)
        ])
        return card
    }

    // Navigation actions from Home.
    @objc private func addDog() { navigationController?.pushViewController(AddDogViewController(), animated: true) }
    @objc private func openManageActivities() { navigationController?.pushViewController(ManageActivitiesViewController(), animated: true) }
    @objc private func openHistory() { navigationController?.pushViewController(ActivityHistoryViewController(), animated: true) }
    @objc private func openProfiles() { navigationController?.pushViewController(DogProfilesViewController(), animated: true) }
    @objc private func openSettings() { navigationController?.pushViewController(SettingsViewController(), animated: true) }
}
