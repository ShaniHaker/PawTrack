import UIKit

final class LocalImageStorageService {
    static let shared = LocalImageStorageService()

    private let directoryName = "DogImages"

    private init() {}

    // Dog photos stay local on this device. Firestore stores only this local path; Firebase Storage is intentionally not used.
    // Save the selected image locally on this device.
    func saveDogImage(_ image: UIImage, dogId: String) throws -> String {
        let directory = try imageDirectory()
        let url = directory.appendingPathComponent("\(dogId).jpg")
        guard let data = image.jpegData(compressionQuality: 0.82) else {
            throw LocalImageStorageError.encodingFailed
        }

        try data.write(to: url, options: .atomic)
        return url.path
    }

    // Load a dog photo from a saved path or file name.
    func loadImage(path: String?) -> UIImage? {
        guard let url = imageURL(path: path), FileManager.default.fileExists(atPath: url.path) else { return nil }
        return UIImage(contentsOfFile: url.path)
    }

    // Delete a local dog photo if the file exists.
    func deleteImage(path: String?) {
        guard let url = imageURL(path: path), FileManager.default.fileExists(atPath: url.path) else { return }
        try? FileManager.default.removeItem(at: url)
    }

    // Load a dog image by using the dog id as the file name.
    func loadImage(dogId: String) -> UIImage? {
        loadImage(path: "\(dogId).jpg")
    }

    // Delete a dog image by using the dog id as the file name.
    func deleteImage(dogId: String) {
        deleteImage(path: "\(dogId).jpg")
    }

    // Build the real image URL from a full path or stored file name.
    private func imageURL(path: String?) -> URL? {
        guard let path, !path.isEmpty else { return nil }
        if FileManager.default.fileExists(atPath: path) {
            return URL(fileURLWithPath: path)
        }

        let fileName = URL(fileURLWithPath: path).lastPathComponent
        return try? imageDirectory().appendingPathComponent(fileName)
    }

    // Create Documents/DogImages if it does not already exist.
    private func imageDirectory() throws -> URL {
        let documents = try FileManager.default.url(
            for: .documentDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let directory = documents.appendingPathComponent(directoryName, isDirectory: true)
        if !FileManager.default.fileExists(atPath: directory.path) {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        return directory
    }
}

enum LocalImageStorageError: LocalizedError {
    case encodingFailed

    var errorDescription: String? {
        "Could not save the selected image."
    }
}
