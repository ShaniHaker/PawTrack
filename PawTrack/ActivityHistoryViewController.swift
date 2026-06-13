import UIKit

final class ActivityHistoryViewController: UIViewController, UITableViewDataSource {
    private let store = MockDataStore.shared
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private let dogFilterButton = PawTrackUI.secondaryButton(title: "All Dogs", symbol: "pawprint")
    private let typeFilterButton = PawTrackUI.secondaryButton(title: "All Types", symbol: "line.3.horizontal.decrease.circle")
    private var dogFilterId: String?
    private var typeFilter: ActivityType?

    // Activities after applying the dog and type filters.
    private var filteredActivities: [DogActivity] {
        store.activities.filter { activity in
            (dogFilterId == nil || activity.dogId == dogFilterId) &&
            (typeFilter == nil || activity.type == typeFilter)
        }
    }

    // Set up Activity History and start listening for data changes.
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Activity History"
        view.backgroundColor = .systemBackground
        buildLayout()
        reloadMenus()
        updateEmptyState()
        NotificationCenter.default.addObserver(self, selector: #selector(dataDidChange), name: .pawTrackDataDidChange, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(showDataError), name: .pawTrackDataError, object: nil)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // Set up the Activity History screen UI.
    private func buildLayout() {
        let filterStack = UIStackView(arrangedSubviews: [dogFilterButton, typeFilterButton])
        filterStack.axis = .horizontal
        filterStack.spacing = 10
        filterStack.distribution = .fillEqually
        filterStack.translatesAutoresizingMaskIntoConstraints = false

        tableView.dataSource = self
        tableView.backgroundColor = .systemBackground
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "HistoryCell")

        view.addSubview(filterStack)
        view.addSubview(tableView)

        NSLayoutConstraint.activate([
            filterStack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            filterStack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),
            filterStack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            filterStack.heightAnchor.constraint(equalToConstant: 44),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.topAnchor.constraint(equalTo: filterStack.bottomAnchor, constant: 8),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    // Rebuild the filter menus from the latest dogs and activity types.
    private func reloadMenus() {
        dogFilterButton.configuration?.title = dogFilterId.flatMap { id in store.dogs.first(where: { $0.id == id })?.name } ?? "All Dogs"
        var dogActions = [UIAction(title: "All Dogs") { [weak self] _ in
            self?.dogFilterId = nil
            self?.reloadMenus()
            self?.tableView.reloadData()
        }]
        dogActions += store.dogs.map { dog in
            UIAction(title: dog.name, image: UIImage(systemName: "pawprint.fill")) { [weak self] _ in
                self?.dogFilterId = dog.id
                self?.reloadMenus()
                self?.tableView.reloadData()
            }
        }
        dogFilterButton.menu = UIMenu(children: dogActions)
        dogFilterButton.showsMenuAsPrimaryAction = true

        typeFilterButton.configuration?.title = typeFilter?.rawValue ?? "All Types"
        var typeActions = [UIAction(title: "All Types") { [weak self] _ in
            self?.typeFilter = nil
            self?.reloadMenus()
            self?.tableView.reloadData()
        }]
        typeActions += ActivityType.allCases.map { type in
            UIAction(title: type.rawValue, image: UIImage(systemName: type.symbolName)) { [weak self] _ in
                self?.typeFilter = type
                self?.reloadMenus()
                self?.tableView.reloadData()
            }
        }
        typeFilterButton.menu = UIMenu(children: typeActions)
        typeFilterButton.showsMenuAsPrimaryAction = true
    }

    // Refresh filters, table rows, and empty state after data changes.
    @objc private func dataDidChange() {
        reloadMenus()
        tableView.reloadData()
        updateEmptyState()
    }

    // Show database errors from the shared store.
    @objc private func showDataError(_ notification: Notification) {
        guard let error = notification.object as? Error, presentedViewController == nil else { return }
        showSimpleAlert(title: "Database Error", message: error.localizedDescription)
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        filteredActivities.count
    }

    // Show one activity history row.
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let activity = filteredActivities[indexPath.row]
        let cell = tableView.dequeueReusableCell(withIdentifier: "HistoryCell", for: indexPath)
        var content = UIListContentConfiguration.subtitleCell()
        content.image = UIImage(systemName: activity.type.symbolName)
        content.text = "\(activity.type.rawValue) - \(activity.dogName)"
        content.secondaryText = [PawTrackUI.dateTimeFormatter.string(from: activity.date), activity.note]
            .filter { !$0.isEmpty }
            .joined(separator: "\n")
        content.textProperties.color = .label
        content.secondaryTextProperties.color = .secondaryLabel
        cell.contentConfiguration = content
        cell.backgroundColor = .secondarySystemGroupedBackground
        return cell
    }

    // Show an empty message when there is no activity history yet.
    private func updateEmptyState() {
        tableView.backgroundView = store.activities.isEmpty
            ? makeEmptyStateView(
                symbolName: "clock.badge.questionmark",
                title: "No activity history yet",
                subtitle: "Add an activity for one of your dogs to see it here."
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
