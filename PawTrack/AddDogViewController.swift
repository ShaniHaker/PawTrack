import Photos
import UIKit

final class AddDogViewController: UIViewController {
    private let nameField = PawTrackUI.roundedTextField("Dog name")
    private let ageField = PawTrackUI.roundedTextField("Age")
    private let weightField = PawTrackUI.roundedTextField("Weight")
    private let notesView = UITextView()
    private let photoImageView = PawTrackUI.dogImageView(image: nil, size: 92)
    private var selectedImage: UIImage?

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Add Dog"
        view.backgroundColor = .systemBackground
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Save", style: .prominent, target: self, action: #selector(saveDog))
        buildLayout()
    }

    // Set up the Add Dog form.
    private func buildLayout() {
        ageField.keyboardType = .numbersAndPunctuation
        weightField.keyboardType = .numbersAndPunctuation

        notesView.font = .preferredFont(forTextStyle: .body)
        notesView.backgroundColor = .secondarySystemBackground
        notesView.textColor = .label
        notesView.layer.cornerRadius = 8
        notesView.translatesAutoresizingMaskIntoConstraints = false

        let photoButton = PawTrackUI.secondaryButton(title: "Choose Photo", symbol: "photo")
        photoButton.addTarget(self, action: #selector(choosePhoto), for: .touchUpInside)

        let saveButton = PawTrackUI.primaryButton(title: "Save Dog", symbol: "checkmark.circle.fill")
        saveButton.addTarget(self, action: #selector(saveDog), for: .touchUpInside)

        let cancelButton = PawTrackUI.secondaryButton(title: "Cancel", symbol: "xmark.circle")
        cancelButton.addTarget(self, action: #selector(cancel), for: .touchUpInside)

        let photoContainer = UIView()
        photoContainer.translatesAutoresizingMaskIntoConstraints = false
        photoContainer.addSubview(photoImageView)

        let stack = UIStackView(arrangedSubviews: [photoContainer, photoButton, nameField, ageField, weightField, notesView, saveButton, cancelButton])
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
            photoButton.heightAnchor.constraint(equalToConstant: 44),
            saveButton.heightAnchor.constraint(equalToConstant: 48),
            cancelButton.heightAnchor.constraint(equalToConstant: 48)
        ])
    }

    // Save the new dog and its optional local photo.
    @objc private func saveDog() {
        let name = nameField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !name.isEmpty else { return }
        let dogId = UUID().uuidString
        var localImagePath: String?

        // Save the selected image locally before saving the dog to Firestore.
        if let selectedImage {
            do {
                localImagePath = try LocalImageStorageService.shared.saveDogImage(selectedImage, dogId: dogId)
            } catch {
                showSimpleAlert(title: "Photo Save Failed", message: error.localizedDescription)
                return
            }
        }

        let dog = Dog(
            id: dogId,
            name: name,
            age: ageField.text?.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty ?? "Unknown",
            weight: weightField.text?.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty ?? "Unknown",
            notes: notesView.text.trimmingCharacters(in: .whitespacesAndNewlines),
            localImagePath: localImagePath
        )
        MockDataStore.shared.addDog(dog)
        navigationController?.popViewController(animated: true)
    }

    // Close the Add Dog screen without saving.
    @objc private func cancel() {
        navigationController?.popViewController(animated: true)
    }

    // Start choosing a photo from the device library.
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

    // Preview the selected dog photo.
    private func updatePhotoImage(_ image: UIImage?) {
        photoImageView.image = image ?? UIImage(systemName: "pawprint.circle.fill")
        photoImageView.tintColor = image == nil ? .systemBlue : nil
        photoImageView.contentMode = image == nil ? .scaleAspectFit : .scaleAspectFill
    }
}

extension AddDogViewController: UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    // Store the selected photo until the user taps Save Dog.
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
        picker.dismiss(animated: true)
        guard let image = info[.originalImage] as? UIImage else { return }
        selectedImage = image
        updatePhotoImage(image)
    }

    // Close the picker when the user cancels.
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }
}

extension String {
    var nonEmpty: String? {
        isEmpty ? nil : self
    }
}
