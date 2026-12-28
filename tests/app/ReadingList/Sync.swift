import Foundation
import Observation

/// Sends what is new on this phone, then takes over what is new on the server.
@MainActor @Observable
final class Sync {
    /// Shown in Settings. Whatever was not sent stays marked for the next run.
    private(set) var failed = false

    private var isRunning = false
    private var isWanted = false
    private let library: Library
    private let account: Account
    private let api: API

    init(library: Library, account: Account, api: API) {
        self.library = library
        self.account = account
        self.api = api
    }

    /// One sync at a time. A call during a sync starts another one after it.
    func run() async {
        isWanted = true
        guard !isRunning else { return }
        isRunning = true
        while isWanted {
            isWanted = false
            await runOnce()
        }
        isRunning = false
    }

    private func runOnce() async {
        guard let token = account.token() else { return }
        do {
            while let book = library.unsentBooks.first {
                try await api.put(book, token: token)
                try stopUnlessSignedIn(with: token)
                library.markSent(book)
            }
            while let note = library.unsentNotes.first {
                try await api.put(note, token: token)
                try stopUnlessSignedIn(with: token)
                library.markSent(note)
            }
            let remote = try await api.library(token: token)
            try stopUnlessSignedIn(with: token)
            library.merge(remote)
            failed = false
        } catch is CancellationError {
            // Nothing failed: the person signed out while this was running.
        } catch let failure as API.Failure where failure.status == 401 {
            if account.token() == token { account.signOut() }
        } catch {
            failed = true
        }
    }

    private func stopUnlessSignedIn(with token: String) throws {
        if account.token() != token { throw CancellationError() }
    }
}
