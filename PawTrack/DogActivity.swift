import Foundation

// One activity record for one dog.
struct DogActivity: Identifiable, Equatable {
    let id: String
    let ownerId: String
    let dogId: String
    let dogName: String
    let type: ActivityType
    let date: Date
    let note: String
    let createdAt: Date?

    var time: Date {
        date
    }

    init(
        id: String = UUID().uuidString,
        ownerId: String = "",
        dogId: String,
        dogName: String,
        type: ActivityType,
        date: Date,
        note: String,
        createdAt: Date? = nil
    ) {
        self.id = id
        self.ownerId = ownerId
        self.dogId = dogId
        self.dogName = dogName
        self.type = type
        self.date = date
        self.note = note
        self.createdAt = createdAt
    }
}
