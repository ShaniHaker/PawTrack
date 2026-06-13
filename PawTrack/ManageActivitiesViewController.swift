import UIKit

final class ManageActivitiesViewController: UIViewController, UISearchBarDelegate {
    private let store = MockDataStore.shared
    private var selectedDog: Dog?
    private var selectedType: ActivityType = .walk
    private var activitySearchText = ""

    private let dogButton = PawTrackUI.secondaryButton(title: "Choose Dog", symbol: "pawprint.fill")
    private let searchBar = UISearchBar()
    private let typeStack = UIStackView()
    private let noteField = PawTrackUI.roundedTextField("Optional note")
    private let datePicker = UIDatePicker()
    private let activitiesStack = UIStackView()
    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Manage Activities"
        view.backgroundColor = .systemBackground
        selectedDog = store.dogs.first
        buildLayout()
        reloadDogMenu()
        reloadActivityTypes()
        reloadActivityCards()
        NotificationCenter.default.addObserver(self, selector: #selector(dataDidChange), name: .pawTrackDataDidChange, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(showDataError), name: .pawTrackDataError, object: nil)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // Set up the Manage Activities screen UI.
    private func buildLayout() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.alwaysBounceVertical = true
        scrollView.keyboardDismissMode = .interactive
        scrollView.contentInset.bottom = 24

        contentStack.axis = .vertical
        contentStack.spacing = 14
        contentStack.translatesAutoresizingMaskIntoConstraints = false

        searchBar.placeholder = "Search activities"
        searchBar.delegate = self
        searchBar.searchBarStyle = .minimal

        typeStack.axis = .vertical
        typeStack.spacing = 10

        datePicker.datePickerMode = .dateAndTime
        datePicker.preferredDatePickerStyle = .compact

        let addButton = PawTrackUI.primaryButton(title: "Add Activity", symbol: "plus.circle.fill")
        addButton.addTarget(self, action: #selector(addActivity), for: .touchUpInside)

        let sectionLabel = UILabel()
        sectionLabel.text = "Added Activities"
        sectionLabel.font = .preferredFont(forTextStyle: .headline)
        sectionLabel.textColor = .label

        activitiesStack.axis = .vertical
        activitiesStack.spacing = 12

        [dogButton, searchBar, typeStack, noteField, datePicker, addButton, sectionLabel, activitiesStack].forEach {
            contentStack.addArrangedSubview($0)
        }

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
            contentStack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -32),
            contentStack.heightAnchor.constraint(greaterThanOrEqualTo: scrollView.frameLayoutGuide.heightAnchor, constant: -40),
            noteField.heightAnchor.constraint(equalToConstant: 46),
            addButton.heightAnchor.constraint(equalToConstant: 48)
        ])
    }

    // Refresh the selected dog menu.
    private func reloadDogMenu() {
        selectedDog = store.dogs.first(where: { $0.id == selectedDog?.id }) ?? store.dogs.first
        dogButton.configuration?.title = selectedDog.map { "Selected dog: \($0.name)" } ?? "No dogs available"
        dogButton.configuration?.subtitle = selectedDog == nil ? nil : "Tap to change dog"
        dogButton.configuration?.image = UIImage(systemName: selectedDog == nil ? "pawprint.fill" : "chevron.down")
        dogButton.configuration?.titleAlignment = .center
        dogButton.menu = UIMenu(children: store.dogs.map { dog in
            UIAction(title: dog.name, image: UIImage(systemName: "pawprint.fill")) { [weak self] _ in
                self?.selectedDog = dog
                self?.reloadDogMenu()
                self?.reloadActivityCards()
            }
        })
        dogButton.showsMenuAsPrimaryAction = true
    }

    // Show activity type buttons, filtered by the search text.
    private func reloadActivityTypes() {
        typeStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let filtered = ActivityType.allCases.filter {
            activitySearchText.isEmpty || $0.rawValue.localizedCaseInsensitiveContains(activitySearchText)
        }

        for chunk in filtered.chunked(into: 2) {
            let row = UIStackView()
            row.axis = .horizontal
            row.spacing = 8
            row.distribution = .fillEqually
            chunk.forEach { type in
                let button = PawTrackUI.secondaryButton(title: type.rawValue, symbol: type.symbolName)
                button.titleLabel?.numberOfLines = 1
                button.titleLabel?.adjustsFontSizeToFitWidth = true
                button.titleLabel?.minimumScaleFactor = 0.82
                button.titleLabel?.lineBreakMode = .byClipping
                button.configuration?.baseBackgroundColor = type == selectedType ? .systemBlue : .systemGray5
                button.configuration?.baseForegroundColor = type == selectedType ? .white : .systemBlue
                button.addAction(UIAction { [weak self] _ in
                    self?.selectedType = type
                    self?.reloadActivityTypes()
                }, for: .touchUpInside)
                row.addArrangedSubview(button)
            }
            typeStack.addArrangedSubview(row)
        }
    }

    // Reload the cards for the currently selected dog.
    private func reloadActivityCards() {
        activitiesStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let activities = store.activities.filter { selectedDog == nil || $0.dogId == selectedDog?.id }

        // Show a small empty message when this dog has no activities.
        if activities.isEmpty {
            let label = UILabel()
            label.text = "No activities yet"
            label.textColor = .secondaryLabel
            label.textAlignment = .center
            activitiesStack.addArrangedSubview(label)
            view.layoutIfNeeded()
            return
        }

        activities.forEach { activitiesStack.addArrangedSubview(makeActivityCard($0)) }
        view.setNeedsLayout()
        view.layoutIfNeeded()
    }

    // Build one activity card.
    private func makeActivityCard(_ activity: DogActivity) -> UIView {
        let card = PawTrackUI.cardView()
        let icon = UIImageView(image: UIImage(systemName: activity.type.symbolName))
        icon.tintColor = .systemBlue
        icon.contentMode = .scaleAspectFit
        icon.translatesAutoresizingMaskIntoConstraints = false

        let title = UILabel()
        title.text = "\(activity.type.rawValue) - \(activity.dogName)"
        title.font = .preferredFont(forTextStyle: .headline)
        title.textColor = .label

        let date = UILabel()
        date.text = PawTrackUI.dateTimeFormatter.string(from: activity.date)
        date.font = .preferredFont(forTextStyle: .subheadline)
        date.textColor = .secondaryLabel

        let note = UILabel()
        note.text = activity.note.isEmpty ? "No note" : activity.note
        note.font = .preferredFont(forTextStyle: .footnote)
        note.textColor = .secondaryLabel
        note.numberOfLines = 0

        let clock = UIImageView(image: UIImage(systemName: "clock.fill"))
        clock.tintColor = .secondaryLabel
        clock.contentMode = .scaleAspectFit
        clock.translatesAutoresizingMaskIntoConstraints = false

        let delete = UIButton(type: .system)
        delete.setImage(UIImage(systemName: "trash"), for: .normal)
        delete.tintColor = .systemRed
        delete.addAction(UIAction { [weak self] _ in self?.store.deleteActivity(id: activity.id) }, for: .touchUpInside)

        let dateStack = UIStackView(arrangedSubviews: [clock, date])
        dateStack.axis = .horizontal
        dateStack.spacing = 6
        dateStack.alignment = .center

        let textStack = UIStackView(arrangedSubviews: [title, dateStack, note])
        textStack.axis = .vertical
        textStack.spacing = 4

        let trailing = UIStackView(arrangedSubviews: [delete])
        trailing.axis = .vertical
        trailing.spacing = 12
        trailing.alignment = .center

        let stack = UIStackView(arrangedSubviews: [icon, textStack, trailing])
        stack.axis = .horizontal
        stack.spacing = 12
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)

        NSLayoutConstraint.activate([
            icon.widthAnchor.constraint(equalToConstant: 34),
            icon.heightAnchor.constraint(equalToConstant: 34),
            clock.widthAnchor.constraint(equalToConstant: 14),
            clock.heightAnchor.constraint(equalToConstant: 14),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 14),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -14)
        ])
        return card
    }

    // Add a new activity for the selected dog.
    @objc private func addActivity() {
        guard let dog = selectedDog else { return }
        let activity = DogActivity(
            dogId: dog.id,
            dogName: dog.name,
            type: selectedType,
            date: datePicker.date,
            note: noteField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        )
        store.addActivity(activity)
        noteField.text = ""
        datePicker.date = Date()
    }

    // Refresh menus and cards after Firebase data changes.
    @objc private func dataDidChange() {
        reloadDogMenu()
        reloadActivityCards()
    }

    // Show database errors from the shared store.
    @objc private func showDataError(_ notification: Notification) {
        guard let error = notification.object as? Error, presentedViewController == nil else { return }
        showSimpleAlert(title: "Database Error", message: error.localizedDescription)
    }

    // Filter activity buttons while the user types.
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        activitySearchText = searchText
        reloadActivityTypes()
    }
}
