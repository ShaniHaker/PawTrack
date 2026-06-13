import FirebaseFirestore
import Foundation

final class FirestoreService {
    static let shared = FirestoreService()

    private let database = Firestore.firestore()

    private init() {}

    // Listen for dogs that belong to the current user.
    func listenDogs(userId: String, onChange: @escaping (Result<[Dog], Error>) -> Void) -> ListenerRegistration {
        dogsCollection(userId: userId)
            .order(by: "createdAt", descending: false)
            .addSnapshotListener { snapshot, error in
                if let error {
                    onChange(.failure(error))
                    return
                }

                let dogs = snapshot?.documents.compactMap { Dog(document: $0) } ?? []
                onChange(.success(dogs))
            }
    }

    // Listen for all activities saved by the current user.
    func listenActivities(userId: String, onChange: @escaping (Result<[DogActivity], Error>) -> Void) -> ListenerRegistration {
        activitiesCollection(userId: userId)
            .order(by: "timestamp", descending: true)
            .addSnapshotListener { snapshot, error in
                if let error {
                    onChange(.failure(error))
                    return
                }

                let activities = snapshot?.documents.compactMap { DogActivity(document: $0) } ?? []
                onChange(.success(activities))
            }
    }

    // Save a new dog under users/{userId}/dogs.
    func saveDog(_ dog: Dog, userId: String, completion: ((Error?) -> Void)? = nil) {
        var data = dog.firestoreData(ownerId: userId)
        data["createdAt"] = FieldValue.serverTimestamp()
        data["updatedAt"] = FieldValue.serverTimestamp()
        dogsCollection(userId: userId).document(dog.id).setData(data, merge: true, completion: completion)
    }

    // Update an existing dog document in Firestore.
    func updateDog(_ dog: Dog, userId: String, completion: ((Error?) -> Void)? = nil) {
        var data = dog.firestoreData(ownerId: userId)
        data["updatedAt"] = FieldValue.serverTimestamp()
        dogsCollection(userId: userId).document(dog.id).setData(data, merge: true, completion: completion)
    }

    // Delete one dog document from Firestore.
    func deleteDog(id: String, userId: String, completion: ((Error?) -> Void)? = nil) {
        dogsCollection(userId: userId).document(id).delete(completion: completion)
    }

    // Delete all activities that belong to one dog.
    func deleteActivities(forDogId dogId: String, userId: String, completion: ((Error?) -> Void)? = nil) {
        activitiesCollection(userId: userId)
            .whereField("dogId", isEqualTo: dogId)
            .getDocuments { [weak self] snapshot, error in
                guard let self else { return }
                if let error {
                    completion?(error)
                    return
                }

                let batch = self.database.batch()
                snapshot?.documents.forEach { batch.deleteDocument($0.reference) }
                batch.commit(completion: completion)
            }
    }

    // Save a new activity under users/{userId}/activities.
    func saveActivity(_ activity: DogActivity, userId: String, completion: ((Error?) -> Void)? = nil) {
        activitiesCollection(userId: userId)
            .document(activity.id)
            .setData(activity.firestoreData(ownerId: userId), completion: completion)
    }

    // Delete one activity document from Firestore.
    func deleteActivity(id: String, userId: String, completion: ((Error?) -> Void)? = nil) {
        activitiesCollection(userId: userId).document(id).delete(completion: completion)
    }

    // Delete all Firestore data for the current user account.
    func deleteUserData(userId: String, completion: @escaping (Error?) -> Void) {
        let userReference = database.collection("users").document(userId)
        let collections = [dogsCollection(userId: userId), activitiesCollection(userId: userId)]
        let group = DispatchGroup()
        var deletionError: Error?

        collections.forEach { collection in
            group.enter()
            collection.getDocuments { [weak self] snapshot, error in
                guard let self else {
                    group.leave()
                    return
                }

                if let error {
                    deletionError = deletionError ?? error
                    group.leave()
                    return
                }

                let batch = self.database.batch()
                snapshot?.documents.forEach { batch.deleteDocument($0.reference) }
                batch.commit { error in
                    if let error {
                        deletionError = deletionError ?? error
                    }
                    group.leave()
                }
            }
        }

        group.notify(queue: .main) {
            if let deletionError {
                completion(deletionError)
                return
            }

            userReference.delete(completion: completion)
        }
    }

    // Path for the current user's dogs.
    private func dogsCollection(userId: String) -> CollectionReference {
        database.collection("users").document(userId).collection("dogs")
    }

    // Path for the current user's activities.
    private func activitiesCollection(userId: String) -> CollectionReference {
        database.collection("users").document(userId).collection("activities")
    }
}

private extension Dog {
    // Turn a Firestore dog document into a Dog model.
    init?(document: QueryDocumentSnapshot) {
        let data = document.data()
        guard
            let name = data["name"] as? String,
            let age = data["age"] as? String,
            let weight = data["weight"] as? String
        else { return nil }

        self.init(
            id: data["id"] as? String ?? document.documentID,
            ownerId: data["ownerId"] as? String ?? "",
            name: name,
            age: age,
            weight: weight,
            notes: data["notes"] as? String ?? "",
            imageName: "pawprint.circle.fill",
            localImagePath: data["localImagePath"] as? String,
            activityCount: 0,
            createdAt: (data["createdAt"] as? Timestamp)?.dateValue(),
            updatedAt: (data["updatedAt"] as? Timestamp)?.dateValue()
        )
    }

    // Turn a Dog model into Firestore fields.
    func firestoreData(ownerId: String) -> [String: Any] {
        [
            "id": id,
            "ownerId": ownerId,
            "name": name,
            "age": age,
            "weight": weight,
            "notes": notes,
            "localImagePath": localImagePath ?? ""
        ]
    }
}

private extension DogActivity {
    // Turn a Firestore activity document into a DogActivity model.
    init?(document: QueryDocumentSnapshot) {
        let data = document.data()
        guard
            let dogId = data["dogId"] as? String,
            let dogName = data["dogName"] as? String,
            let activityType = data["activityType"] as? String,
            let type = ActivityType(rawValue: activityType),
            let timestamp = data["timestamp"] as? Timestamp
        else { return nil }

        self.init(
            id: data["id"] as? String ?? document.documentID,
            ownerId: data["ownerId"] as? String ?? "",
            dogId: dogId,
            dogName: dogName,
            type: type,
            date: timestamp.dateValue(),
            note: data["note"] as? String ?? "",
            createdAt: (data["createdAt"] as? Timestamp)?.dateValue()
        )
    }

    // Turn an activity model into Firestore fields.
    func firestoreData(ownerId: String) -> [String: Any] {
        [
            "id": id,
            "ownerId": ownerId,
            "dogId": dogId,
            "dogName": dogName,
            "activityType": type.rawValue,
            "note": note,
            "timestamp": Timestamp(date: date),
            "createdAt": FieldValue.serverTimestamp()
        ]
    }
}
