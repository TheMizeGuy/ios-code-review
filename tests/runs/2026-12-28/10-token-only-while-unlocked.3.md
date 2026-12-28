# iOS review: sign-in token accessibility, uncommitted change on b93c582

Engineering: **NEEDS WORK** (1)
Submission: **READY** (the change adds no rejection cause; finding 1 is still a reason not to ship)

Not checked:
- **Finding 1 on a device:** I read the code and did not run it. To confirm it, sign in on a phone with a passcode, lock it and trigger the nightly task.
- **App icon:** the checkout has no asset catalog or app icon, and `project.yml` names none. If the real project doesn't add one, the upload will be refused. This is older than the change.
- **App Store Connect:** the privacy labels and metadata can't be seen from here.

## 1. P1: The nightly sync signs people out when it runs on a locked phone
`ReadingList/Keychain.swift:16`, which breaks `ReadingList/Account.swift:33-39`; introduced, read

`kSecAttrAccessibleWhenUnlockedThisDeviceOnly` does what the security review asked. However, the app also reads the token in the background, and it treats any failed read as "no token":

1. The person signs in on this build, so the token is saved with the new setting.
2. When the app goes to the background, `Nightly.schedule()` requests a refresh from 3:00, when the phone is usually locked.
3. `Nightly.run` calls `sync.run()`, which calls `account.token()`. The keychain refuses the read because the phone is locked.
4. `Keychain.token()` returns `nil` for every error, so "locked" looks the same as "missing".
5. `Account.token()` then calls `signOut()`, which asks the keychain to delete the token and removes the stored email. Unlocking the phone does not undo this.

**What the person sees:** no message at all. `Sync.runOnce` returns without setting `failed`, and only Settings shows the sign-in form again. Until they notice, changes stop syncing between their devices. If they sign in again, it can happen again the next night. Books and notes on the phone are not lost.

A sync still running when the phone locks can hit the same path through `Sync.stopUnlessSignedIn`.

**Easy to miss in testing:** an updated app keeps working with the old token until the next sign-in. A phone without a passcode never shows the problem.

Fix: sign out only when the token is really missing.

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
func token() -> String? {
    guard email != nil else { return nil }
    do {
        if let token = try Keychain.token() { return token }
    } catch {
        return nil // Unreadable for now, for example while locked. Still signed in.
    }
    signOut() // A phone set up from another phone's backup.
    return nil
}
```

**Decision for the caller:** this stops the sign-outs, but the nightly sync still can't run on a locked phone.
- **Keep the requirement as written:** use the fix above. The nightly backup still runs, and syncing waits until the app is next opened, which `RootView` already does.
- **Keep the nightly sync:** also switch to `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`. The token still never moves to another phone, but it stays readable while locked after the first unlock. The security review would have to accept that.

Sources: the comments on these constants in the SDK's `SecItem.h`, and Apple's "Restricting keychain item accessibility".

## Smaller points
- P3 `ReadingList/Account.swift:33`: no test covers a token that can't be read. Put the keychain read behind something a test can replace, then check that "locked" keeps the account and "missing" signs out.

## Held
On the paths I traced, moving to a new phone held: the token stays behind and the app shows the sign-in form. Saving at the next sign-in also held, because it replaces the old item and applies the new setting.
