import Photos
import UIKit

final class EditDogProfileViewController: UIViewController {
    private var dog: Dog
    private let store = MockDataStore.shared
    private lazy var photoImageView = PawTrackUI.dogImageView(image: store.dogPhoto(for: dog.id), size: 92)
    private let nameField = PawTrackUI.roundedTextField("Name")
    private let ageField = PawTrackUI.roundedTextField("Age")
    private let weightField = PawTrackUI.roundedTextField("Weight")
    private let notesView = UITextView()

    init(dog: Dog) {
        self.dog = dog
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Edit Profile"
        view.backgroundColor = .systemBackground
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Save", style: .prominent, target: self, action: #selector(saveChanges))
        buildLayout()
        fillForm()
    }

    // Set up the edit dog profile form.
    private func buildLayout() {
        notesView.font = .preferredFont(forTextStyle: .body)
        notesView.backgroundColor = .secondarySystemBackground
        notesView.textColor = .label
        notesView.layer.cornerRadius = 8
        notesView.translatesAutoresizingMaskIntoConstraints = false

        let saveButton = PawTrackUI.primaryButton(title: "Save Changes", symbol: "checkmark.circle.fill")
        saveButton.addTarget(self, action: #selector(saveChanges), for: .touchUpInside)

        let choosePhotoButton = PawTrackUI.secondaryButton(title: "Choose Photo", symbol: "photo")
        choosePhotoButton.addTarget(self, action: #selector(choosePhoto), for: .touchUpInside)

        let removePhotoButton = PawTrackUI.secondaryButton(title: "Remove Photo", symbol: "photo.badge.minus")
        removePhotoButton.configuration?.baseForegroundColor = .systemRed
        removePhotoButton.addTarget(self, action: #selector(removePhoto), for: .touchUpInside)

        let deleteButton = PawTrackUI.secondaryButton(title: "Delete Dog", symbol: "trash")
        deleteButton.configuration?.baseForegroundColor = .systemRed
        deleteButton.addTarget(self, action: #selector(deleteDog), for: .touchUpInside)

        let photoContainer = UIView()
        photoContainer.translatesAutoresizingMaskIntoConstraints = false
        photoContainer.addSubview(photoImageView)

        let stack = UIStackView(arrangedSubviews: [photoContainer, choosePhotoButton, removePhotoButton, nameField, ageField, weightField, notesView, saveButton, deleteButton])
        stack.axis = .vertical
        stack.spacing = 14
        stack.alignment = .fill
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 18),
            stack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -18),
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 18),
            photoContainer.heightAnchor.constraint(equalToConstant: 96),
            photoImageView.centerXAnchor.constraint(equalTo: photoContainer.centerXAnchor),
            photoImageView.centerYAnchor.constraint(equalTo: photoContainer.centerYAnchor),
            nameField.heightAnchor.constraint(equalToConstant: 46),
            ageField.heightAnchor.constraint(equalToConstant: 46),
            weightField.heightAnchor.constraint(equalToConstant: 46),
            notesView.heightAnchor.constraint(equalToConstant: 110),
            choosePhotoButton.heightAnchor.constraint(equalToConstant: 44),
            removePhotoButton.heightAnchor.constraint(equalToConstant: 44),
            saveButton.heightAnchor.constraint(equalToConstant: 48),
            deleteButton.heightAnchor.constraint(equalToConstant: 48)
        ])
    }

    // Fill the form with the selected dog's current data.
    private func fillForm() {
        nameField.text = dog.name
        ageField.text = dog.age
        weightField.text = dog.weight
        notesView.text = dog.notes
    }

    // Save profile changes back to Firestore.
    @objc private func saveChanges() {
        dog.name = nameField.text?.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty ?? dog.name
        dog.age = ageField.text?.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty ?? "Unknown"
        dog.weight = weightField.text?.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty ?? "Unknown"
        dog.notes = notesView.text.trimmingCharacters(in: .whitespacesAndNewlines)
        dog.localImagePath = store.dogs.first(where: { $0.id == dog.id })?.localImagePath
        store.updateDog(dog)
        navigationController?.popViewController(animated: true)
    }

    // Delete this dog profile.
    @objc private func deleteDog() {
        store.deleteDog(id: dog.id)
        navigationController?.popViewController(animated: true)
    }

    // Start choosing a new profile photo.
    @objc private func choosePhoto() {
        requestFullPhotoLibraryAccess()
    }

    // Ask for full photo library access before opening the picker.
    private func requestFullPhotoLibraryAccess() {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)

        switch status {
        case .authorized:
            presentPhotoLibrary()
        case .notDetermined:
            PHPhotoLibrary.requestAuthorization(for: .readWrite) { [weak self] newStatus in
                DispatchQueue.main.async {
                    if newStatus == .authorized {
                        self?.presentPhotoLibrary()
                    } else {
                        self?.showFullPhotoAccessRequiredAlert()
                    }
                }
            }
        case .limited, .denied, .restricted:
            showFullPhotoAccessRequiredAlert()
        @unknown default:
            showFullPhotoAccessRequiredAlert()
        }
    }

    // Show the normal iOS photo library picker.
    private func presentPhotoLibrary() {
        guard UIImagePickerController.isSourceTypeAvailable(.photoLibrary) else { return }
        let picker = UIImagePickerController()
        picker.sourceType = .photoLibrary
        picker.delegate = self
        present(picker, animated: true)
    }

    // Show a helpful message if photo access is not allowed.
    private func showFullPhotoAccessRequiredAlert() {
        let alert = UIAlertController(
            title: "Full Photo Access Needed",
            message: "PawTrack needs access to your photos so you can choose a dog profile picture.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Open Settings", style: .default) { _ in
            guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
            UIApplication.shared.open(url)
        })
        present(alert, animated: true)
    }

    // Remove the local dog photo and update Firestore.
    @objc private func removePhoto() {
        store.removeDogPhoto(for: dog.id)
        updatePhotoImage(nil)
    }

    // Update the image preview on this screen.
    private func updatePhotoImage(_ image: UIImage?) {
        photoImageView.image = image ?? UIImage(systemName: "pawprint.circle.fill")
        photoImageView.tintColor = image == nil ? .systemBlue : nil
        photoImageView.contentMode = image == nil ? .scaleAspectFit : .scaleAspectFill
    }
}

extension EditDogProfileViewController: UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    // Save the selected profile photo locally.
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
        picker.dismiss(animated: true)
        guard let image = info[.originalImage] as? UIImage else { return }
        updatePhotoImage(image)
        store.setDogPhoto(image, for: dog.id)
    }

    // Close the picker when the user cancels.
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }
}
