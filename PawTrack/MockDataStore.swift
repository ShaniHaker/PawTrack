import FirebaseDatabase
import FirebaseFirestore
import UIKit

extension Notification.Name {
    static let pawTrackDataDidChange = Notification.Name("pawTrackDataDidChange")
    static let pawTrackDataError = Notification.Name("pawTrackDataError")
}

final class MockDataStore {
    static let shared = MockDataStore()

    private(set) var dogs: [Dog] = []
    private(set) var activities: [DogActivity] = []

    private let authService = AuthService.shared
    private let firestoreService = FirestoreService.shared
    private let realtimeStatusService = RealtimeStatusService.shared
    private let imageStorageService = LocalImageStorageService.shared

    private var currentUserId: String?
    private var dogsListener: ListenerRegistration?
    private var activitiesListener: ListenerRegistration?
    private var statusHandle: DatabaseHandle?
    private var todayCountsByDogId: [String: Int] = [:]

    private init() {}

    // Start Firebase listeners for the logged in user.
    func startForCurrentUser() {
        guard let userId = authService.currentUserId else {
            reset()
            return
        }

        guard currentUserId != userId else { return }
        stopListening()
        currentUserId = userId

        // Load only the dogs that belong to the current user.
        dogsListener = firestoreService.listenDogs(userId: userId) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let dogs):
                    self?.dogs = dogs
                    self?.applyTodayCounts()
                    self?.postChange()
                case .failure(let error):
                    self?.postError(error)
                }
            }
        }

        // Load only the activities that belong to the current user.
        activitiesListener = firestoreService.listenActivities(userId: userId) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let activities):
                    self?.activities = activities
                    self?.postChange()
                case .failure(let error):
                    self?.postError(error)
                }
            }
        }

        // Listen for today's activity counts by dog id.
        statusHandle = realtimeStatusService.listenDailyStatus(userId: userId) { [weak self] counts in
            DispatchQueue.main.async {
                self?.todayCountsByDogId = counts
                self?.applyTodayCounts()
                self?.postChange()
            }
        }
    }

    // Clear local arrays and stop Firebase listeners.
    func reset() {
        stopListening()
        currentUserId = nil
        dogs = []
        activities = []
        todayCountsByDogId = [:]
        postChange()
    }

    // Save the new dog to Firestore.
    func addDog(_ dog: Dog) {
        guard let userId = currentUserId else { return }
        var dog = dog
        dog.ownerId = userId
        firestoreService.saveDog(dog, userId: userId) { [weak self] error in
            if let error { self?.postError(error) }
        }
    }

    // Update the dog in Firestore.
    func updateDog(_ dog: Dog) {
        guard let userId = currentUserId else { return }
        var dog = dog
        dog.ownerId = userId
        firestoreService.updateDog(dog, userId: userId) { [weak self] error in
            if let error { self?.postError(error) }
        }
    }

    // Delete a dog, its activities, local image, and daily status.
    func deleteDog(id: String) {
        guard let userId = currentUserId else { return }
        let localImagePath = dogs.first(where: { $0.id == id })?.localImagePath
        firestoreService.deleteActivities(forDogId: id, userId: userId) { [weak self] error in
            if let error { self?.postError(error) }
        }
        firestoreService.deleteDog(id: id, userId: userId) { [weak self] error in
            if let error {
                self?.postError(error)
            } else {
                self?.imageStorageService.deleteImage(path: localImagePath)
                self?.realtimeStatusService.removeStatus(userId: userId, dogId: id)
            }
        }
    }

    // Save an activity and then update today's count for that dog.
    func addActivity(_ activity: DogActivity) {
        guard let userId = currentUserId else { return }
        let activity = DogActivity(
            id: activity.id,
            ownerId: userId,
            dogId: activity.dogId,
            dogName: activity.dogName,
            type: activity.type,
            date: activity.date,
            note: activity.note
        )
        firestoreService.saveActivity(activity, userId: userId) { [weak self] error in
            if let error {
                self?.postError(error)
            } else {
                self?.updateRealtimeStatus(forDogId: activity.dogId, userId: userId, including: activity)
            }
        }
    }

    // Delete an activity and recalculate today's count for that dog.
    func deleteActivity(id: String) {
        guard let userId = currentUserId else { return }
        let dogId = activities.first(where: { $0.id == id })?.dogId
        firestoreService.deleteActivity(id: id, userId: userId) { [weak self] error in
            if let error {
                self?.postError(error)
            } else if let dogId {
                self?.recalculateRealtimeStatus(forDogId: dogId, userId: userId, excludingActivityId: id)
            }
        }
    }

    // Return the daily count that came from Realtime Database.
    func todayActivityCount(for dogId: String) -> Int {
        todayCountsByDogId[dogId] ?? 0
    }

    // Load the local dog photo for cards and profiles.
    func dogPhoto(for dogId: String) -> UIImage? {
        imageStorageService.loadImage(path: dogs.first(where: { $0.id == dogId })?.localImagePath)
    }

    // Save a selected photo locally and update the dog document.
    func setDogPhoto(_ image: UIImage, for dogId: String) {
        guard var dog = dogs.first(where: { $0.id == dogId }) else { return }
        do {
            dog.localImagePath = try imageStorageService.saveDogImage(image, dogId: dogId)
            updateDog(dog)
        } catch {
            postError(error)
        }
    }

    // Remove the local photo and clear the Firestore image path.
    func removeDogPhoto(for dogId: String) {
        guard var dog = dogs.first(where: { $0.id == dogId }) else { return }
        imageStorageService.deleteImage(path: dog.localImagePath)
        dog.localImagePath = nil
        updateDog(dog)
    }

    // Remove active Firebase listeners.
    private func stopListening() {
        dogsListener?.remove()
        activitiesListener?.remove()
        dogsListener = nil
        activitiesListener = nil

        if let currentUserId, let statusHandle {
            realtimeStatusService.removeDailyStatusListener(userId: currentUserId, handle: statusHandle)
        }
        statusHandle = nil
    }

    // Copy Realtime Database counts onto the local dog models.
    private func applyTodayCounts() {
        dogs = dogs.map { dog in
            var updatedDog = dog
            updatedDog.activityCount = todayCountsByDogId[dog.id] ?? 0
            return updatedDog
        }
    }

    // Update today's activity count for this dog after adding an activity.
    private func updateRealtimeStatus(forDogId dogId: String, userId: String, including activity: DogActivity) {
        var relevantActivities = activities.filter { $0.dogId == dogId }
        if !relevantActivities.contains(where: { $0.id == activity.id }) {
            relevantActivities.append(activity)
        }
        saveRealtimeStatus(forDogId: dogId, userId: userId, activities: relevantActivities)
    }

    // Recalculate today's count for this dog after deleting an activity.
    private func recalculateRealtimeStatus(forDogId dogId: String, userId: String, excludingActivityId: String) {
        let relevantActivities = activities.filter { $0.dogId == dogId && $0.id != excludingActivityId }
        saveRealtimeStatus(forDogId: dogId, userId: userId, activities: relevantActivities)
    }

    // Count only today's activities and save the number in Realtime Database.
    private func saveRealtimeStatus(forDogId dogId: String, userId: String, activities: [DogActivity]) {
        let uniqueActivitiesById = Dictionary(grouping: activities, by: \.id).compactMap { $0.value.first }
        let todaysActivities = uniqueActivitiesById.filter { Calendar.current.isDateInToday($0.date) }
        let lastActivityDate = todaysActivities.map(\.date).max()
        realtimeStatusService.updateStatus(
            userId: userId,
            dogId: dogId,
            activitiesToday: todaysActivities.count,
            lastActivityDate: lastActivityDate
        )
    }

    // Tell screens to refresh their data.
    private func postChange() {
        NotificationCenter.default.post(name: .pawTrackDataDidChange, object: nil)
    }

    // Tell screens to show a database error.
    private func postError(_ error: Error) {
        NotificationCenter.default.post(name: .pawTrackDataError, object: error)
    }
}
