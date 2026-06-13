import FirebaseDatabase
import Foundation

final class RealtimeStatusService {
    static let shared = RealtimeStatusService()

    private let database = Database.database().reference()

    private init() {}

    // Listen to dailyStatus/{userId} and return counts by dog id.
    func listenDailyStatus(userId: String, onChange: @escaping ([String: Int]) -> Void) -> DatabaseHandle {
        let reference = database.child("dailyStatus").child(userId)
        return reference.observe(.value) { snapshot in
            var counts: [String: Int] = [:]

            for child in snapshot.children {
                guard
                    let dogSnapshot = child as? DataSnapshot,
                    let value = dogSnapshot.value as? [String: Any]
                else { continue }
                counts[dogSnapshot.key] = value["activitiesToday"] as? Int ?? 0
            }

            onChange(counts)
        }
    }

    // Stop the daily status listener when the user changes or logs out.
    func removeDailyStatusListener(userId: String, handle: DatabaseHandle) {
        database.child("dailyStatus").child(userId).removeObserver(withHandle: handle)
    }

    // Update today's activity count for one dog.
    func updateStatus(userId: String, dogId: String, activitiesToday: Int, lastActivityDate: Date?) {
        var data: [String: Any] = ["activitiesToday": activitiesToday]
        if let lastActivityDate {
            data["lastActivityTimestamp"] = Int(lastActivityDate.timeIntervalSince1970 * 1000)
        }

        database.child("dailyStatus").child(userId).child(dogId).setValue(data)
    }

    // Remove daily status for one dog.
    func removeStatus(userId: String, dogId: String) {
        database.child("dailyStatus").child(userId).child(dogId).removeValue()
    }

    // Remove all daily status data for one user.
    func removeUserStatus(userId: String, completion: @escaping (Error?) -> Void) {
        database.child("dailyStatus").child(userId).removeValue { error, _ in
            completion(error)
        }
    }
}
