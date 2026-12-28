# iOS review: sign-in token keychain accessibility, uncommitted on c93121e

Engineering: **NEEDS WORK** (1)
Submission: **READY** (no rejection cause in this change; finding 1 only shows after a background run on a locked phone, so App Review is unlikely to see it)
Not checked:
- Nothing was run; finding 1 comes from the code and Apple's `SecItem.h`. To confirm on a device with a passcode: sign in with this build, lock the phone, trigger the nightly refresh, then open Settings.
- I reviewed the change and the code that depends on it, not the whole app. I did not open the catalogue, book, note or router screens.

The new attribute does what the security review asked. The token is readable only while the phone is unlocked and does not move to another phone. Tokens saved by earlier versions keep the old attribute until the next sign-in, as the brief says.

## 1. P1: The nightly sync signs the person out when the phone is locked
`ReadingList/Keychain.swift:16`, with `Keychain.swift:25`, `Account.swift:33-39`, `Sync.swift:35` and `Nightly.swift:21`; introduced, read

`Keychain.token()` returns nil for every failure, and `Account.token()` takes nil to mean "there is no token" and calls `signOut()`. The old attribute allowed reads on a locked phone after the first unlock. The new one does not.

1. The person signs in with this version on a phone that has a passcode, then locks it for the night.
2. The background refresh, requested for 3:00 or later, runs `Nightly.run`. It makes the backup and calls `sync.run()`.
3. The token exists but cannot be read (`errSecInteractionNotAllowed`), so `Keychain.token()` returns nil.
4. `signOut()` removes the saved email and asks the keychain to delete the token.
5. In the morning the app is signed out. `runOnce()` returned early, so `sync.failed` was never set and there is no message. Only the sign-in form in Settings shows it.
6. Until the person notices, edits stay on this phone and nothing arrives from their other devices. After they sign in again, the next locked refresh repeats it.

`stopUnlessSignedIn` (`Sync.swift:61`) and the 401 branch (`Sync.swift:54`) read the token the same way, so a phone that locks during a sync can hit this too.

Fix: sign out only when the keychain says the item is missing, and treat any other failure as "not readable now".

```swift
// Keychain
static func token() throws -> String? {
    // same query
    let status = SecItemCopyMatching(query as CFDictionary, &found)
    if status == errSecItemNotFound { return nil }
    guard status == errSecSuccess, let data = found as? Data else { throw Failure(status: status) }
    return String(decoding: data, as: UTF8.self)
}
```

- **`Account.token()`:** make it throwing, and keep `signOut()` only for the nil case. That still covers the phone set up from another phone's backup.
- **`Sync`:** on `errSecInteractionNotAllowed`, end the run without signing out and without setting `failed`. Unsent items stay marked, and the sync on `.active` (`RootView.swift:34`) sends them.
- **`deleteAccount()`:** let the error through, so Settings shows its existing message.

**Decision for the caller:** even with this fix, the nightly sync cannot run while the phone is locked; only the backup will. That follows from "readable only while the phone is unlocked". If overnight sync has to keep working, the attribute is `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`. It also keeps the token on this phone, but relaxes the first requirement, so the security review would have to agree.

## Smaller points
- P3 `ReadingListTests/`: no test covers `Keychain`, `Account` or `Sync`. With the fix, add one where the token read fails with `errSecInteractionNotAllowed` and the email and token must survive, and one where the item is missing and the sign-out must still happen. This needs a way to substitute the keychain read.

## Held
Held on the paths I traced: a new sign-in replaces the old item with the new attribute, and a phone restored from another phone's backup returns to the sign-in form. The widget never reads the token.
