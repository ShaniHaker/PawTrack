import Foundation

// Dog profile data that can be saved to Firestore later.
struct Dog: Identifiable, Equatable {
    let id: String
    var ownerId: String
    var name: String
    var age: String
    var weight: String
    var notes: String
    var imageName: String
    var localImagePath: String?
    var activityCount: Int
    var createdAt: Date?
    var updatedAt: Date?

    init(
        id: String = UUID().uuidString,
        ownerId: String = "",
        name: String,
        age: String,
        weight: String,
        notes: String,
        imageName: String = "pawprint.circle.fill",
        localImagePath: String? = nil,
        activityCount: Int = 0,
        createdAt: Date? = nil,
        updatedAt: Date? = nil
    ) {
        self.id = id
        self.ownerId = ownerId
        self.name = name
        self.age = age
        self.weight = weight
        self.notes = notes
        self.imageName = imageName
        self.localImagePath = localImagePath
        self.activityCount = activityCount
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
