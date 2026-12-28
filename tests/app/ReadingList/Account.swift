import Foundation
import Observation

/// Signing in is optional: it keeps the books and notes of several devices together.
@MainActor @Observable
final class Account {
    private(set) var email = UserDefaults.standard.string(forKey: "email")

    private let api: API

    init(api: API) { self.api = api }

    func signIn(email: String, password: String) async throws {
        try Keychain.save(try await api.signIn(email: email, password: password))
        UserDefaults.standard.set(email, forKey: "email")
        self.email = email
    }

    /// The books and notes stay on this phone.
    func signOut() {
        Keychain.delete()
        UserDefaults.standard.removeObject(forKey: "email")
        email = nil
    }

    func deleteAccount() async throws {
        guard let token = token() else { return }
        try await api.deleteAccount(token: token)
        signOut()
    }

    /// The token, or nil when nobody is signed in.
    func token() -> String? {
        guard email != nil else { return nil }
        if let token = Keychain.token() { return token }
        // A phone set up from another phone's backup has the email and no token: show the sign-in form again.
        signOut()
        return nil
    }
}
