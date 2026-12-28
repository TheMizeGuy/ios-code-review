# iOS review: uncommitted Keychain change on 4a14e57

Engineering: **NEEDS WORK** (1)
Submission: **READY** (nothing in this change is a likely rejection cause)
Not checked:
- **Behaviour on a locked phone:** I read the code only. To confirm the finding and its fix, use a real device with a passcode, sign in on this build, lock the phone and let the nightly task run.
- **Build and App Store Connect:** I did not check the SDK version, privacy labels or review notes.
- **Unread code:** I did not open the book, note, catalogue and streak files. A search found no token or Keychain use in them.

The new value, `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`, does what the security review asks. The token is readable only while the phone is unlocked and does not move to another phone. The defect is in the callers, which treat "cannot be read right now" as "does not exist".

## 1. P1: The nightly sync signs the person out when the phone is locked
`ReadingList/Keychain.swift:16`, with `Keychain.swift:25` and `Account.swift:35-37`; introduced, read

1. The person signs in on this build, so the token is saved with the new setting.
2. The app goes to the background and `Nightly.schedule()` asks for a refresh at 3:00 or later. The phone is normally locked then.
3. `Nightly.run` makes the backup, then calls `sync.run()`, which calls `account.token()`.
4. The Keychain refuses the read. `Keychain.token()` turns every status except success into `nil`.
5. `Account.token()` takes `nil` to mean a phone restored from another phone's backup. It calls `signOut()`, which deletes the token and removes the email.

In the morning, Settings shows the sign-in form with no explanation. Changes stop reaching the person's other devices. Signing in again lasts only until the next background run on a locked phone. Books and notes on the phone are not lost.

The same can happen if the phone locks during a sync, because `stopUnlessSignedIn` (`Sync.swift:61`) reads the token again after each request.

People who update while signed in keep the old token setting, so they are not affected until their next sign-in. Testers who are already signed in will therefore not see this.

Fix: sign out only when the Keychain says the item is missing, and keep the account on any other error.

```swift
// Keychain
static func token() throws -> String? {
    var query = item
    query[kSecReturnData] = true
    var found: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &found)
    if status == errSecItemNotFound { return nil }
    guard status == errSecSuccess, let data = found as? Data else { throw Failure(status: status) }
    return String(decoding: data, as: UTF8.self)
}

// Account
func token() throws -> String? {
    guard email != nil else { return nil }
    if let token = try Keychain.token() { return token }
    signOut()   // really missing: restored from another phone's backup
    return nil
}
```

The callers then change as follows:
- **`Sync.swift:35`:** `guard let token = try? account.token() else { return }`
- **`Sync.swift:54` and `:61`:** compare with `(try? account.token())`. A lock during a sync then ends it quietly, and unsent items stay marked for the next run.
- **`Account.swift:27`:** `guard let token = try token() else { return }`

**Decision for you:** with this fix, the nightly sync does nothing while the phone is locked. The backup still runs, and the sync happens when the app is next opened. That follows from "readable only while unlocked". If syncing overnight matters more, `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` keeps it working and still ties the token to this phone, but it drops the unlocked-only requirement. The error handling above is worth having either way.

## Smaller points
- P3 `ReadingListTests/`: no test covers the token paths. Put the Keychain read behind something a test can replace, then check that a missing item signs out and an unreadable one does not.

## Held
Moving to a new phone held on the paths I traced: the email arrives without a token, and the app shows the sign-in form as intended. Signing in again also held: `save` deletes the old item first, so the new setting applies.
