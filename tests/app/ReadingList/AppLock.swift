import LocalAuthentication
import Observation
import SwiftUI

/// Asks for Face ID or the passcode before the library is shown, if the person wants that.
@MainActor @Observable
final class AppLock {
    var isOn: Bool {
        didSet { UserDefaults.standard.set(isOn, forKey: "lock") }
    }
    private(set) var isLocked: Bool

    init() {
        let isOn = UserDefaults.standard.bool(forKey: "lock")
        self.isOn = isOn
        isLocked = isOn
    }

    func lock() { isLocked = isOn }

    func unlock() async {
        let context = LAContext()
        // A phone without a passcode has nothing to ask for.
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: nil) else {
            isLocked = false
            return
        }
        let passed = try? await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Open your reading list")
        if passed == true { isLocked = false }
    }
}

struct LockView: View {
    @Environment(AppLock.self) private var lock

    var body: some View {
        ContentUnavailableView {
            Label("Your reading list is locked", systemImage: "lock")
        } actions: {
            Button("Unlock") { Task { await lock.unlock() } }
                .buttonStyle(.borderedProminent)
        }
        .background(Color(.systemBackground), ignoresSafeAreaEdges: .all)
    }
}
