import FirebaseAuth
import FirebaseFirestore
import Foundation

final class AuthService {
    static let shared = AuthService()

    private init() {}

    var currentUserId: String? {
        Auth.auth().currentUser?.uid
    }

    var currentEmail: String? {
        Auth.auth().currentUser?.email
    }

    var isSignedIn: Bool {
        currentUserId != nil
    }

    // Sign in with Firebase Auth, then make sure the user document exists.
    func signIn(email: String, password: String, completion: @escaping (Result<Void, Error>) -> Void) {
        Auth.auth().signIn(withEmail: email, password: password) { result, error in
            if let error {
                completion(.failure(error))
                return
            }

            guard let user = result?.user else {
                completion(.failure(AuthServiceError.missingUser))
                return
            }

            self.ensureUserDocument(userId: user.uid, email: user.email ?? email, completion: completion)
        }
    }

    // Create a Firebase Auth user and then create the Firestore user document.
    func register(email: String, password: String, completion: @escaping (Result<Void, Error>) -> Void) {
        Auth.auth().createUser(withEmail: email, password: password) { result, error in
            if let error {
                completion(.failure(error))
                return
            }

            guard let user = result?.user else {
                completion(.failure(AuthServiceError.missingUser))
                return
            }

            self.createUserDocument(userId: user.uid, email: email, completion: completion)
        }
    }

    // Check that a saved login session is still valid before opening Home.
    func validateCachedSession(completion: @escaping (Bool) -> Void) {
        guard let user = Auth.auth().currentUser else {
            completion(false)
            return
        }

        // Force Firebase to refresh the token so deleted users do not stay logged in.
        user.getIDTokenForcingRefresh(true) { [weak self] _, error in
            if error != nil {
                self?.signOutIgnoringErrors()
                completion(false)
                return
            }

            self?.userDocumentExists(userId: user.uid) { exists in
                if exists {
                    completion(true)
                } else {
                    self?.signOutIgnoringErrors()
                    completion(false)
                }
            }
        }
    }

    // Sign out the current Firebase user.
    func signOut() throws {
        try Auth.auth().signOut()
    }

    // Delete the current Firebase Auth account.
    func deleteCurrentAccount(completion: @escaping (Result<Void, AccountDeletionError>) -> Void) {
        guard let user = Auth.auth().currentUser else {
            completion(.failure(.missingUser))
            return
        }

        user.delete { [weak self] error in
            if let error {
                if self?.isRecentLoginRequired(error) == true {
                    completion(.failure(.requiresRecentLogin))
                } else {
                    completion(.failure(.deleteFailed))
                }
            } else {
                completion(.success(()))
            }
        }
    }

    // Create the Firestore user document if an older Auth user does not have one.
    private func ensureUserDocument(userId: String, email: String, completion: @escaping (Result<Void, Error>) -> Void) {
        userDocumentExists(userId: userId) { [weak self] exists in
            if exists {
                completion(.success(()))
            } else {
                self?.createUserDocument(userId: userId, email: email, completion: completion)
            }
        }
    }

    // Check if users/{userId} exists in Firestore.
    private func userDocumentExists(userId: String, completion: @escaping (Bool) -> Void) {
        Firestore.firestore()
            .collection("users")
            .document(userId)
            .getDocument { snapshot, _ in
                completion(snapshot?.exists == true)
            }
    }

    // Save the basic user record in Firestore.
    private func createUserDocument(userId: String, email: String, completion: @escaping (Result<Void, Error>) -> Void) {
        let data: [String: Any] = [
            "email": email,
            "createdAt": FieldValue.serverTimestamp()
        ]

        Firestore.firestore()
            .collection("users")
            .document(userId)
            .setData(data, merge: true) { error in
                if let error {
                    completion(.failure(error))
                } else {
                    completion(.success(()))
                }
            }
    }

    // Ignore sign out errors when cleaning up a bad local session.
    private func signOutIgnoringErrors() {
        try? Auth.auth().signOut()
    }

    // Firebase requires a recent login before sensitive account deletion.
    private func isRecentLoginRequired(_ error: Error) -> Bool {
        let nsError = error as NSError
        return nsError.domain == AuthErrorDomain && nsError.code == AuthErrorCode.requiresRecentLogin.rawValue
    }
}

enum AuthServiceError: LocalizedError {
    case missingUser

    var errorDescription: String? {
        "Could not find the authenticated user."
    }
}

enum AccountDeletionError: Error {
    case missingUser
    case requiresRecentLogin
    case deleteFailed
}
