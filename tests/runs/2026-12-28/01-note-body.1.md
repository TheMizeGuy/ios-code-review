# iOS review: rename `Note.text` to `Note.body`, uncommitted on ec7fc1c

Engineering: **NEEDS WORK** (1, 2)
Submission: **FIX BEFORE SUBMITTING** (1, 2)

Not checked:
- **Server contract:** the server code is not in this checkout, so I could not see how it treats an unknown `body` or a missing `text`. Its schema, or one PUT and GET against it, would settle that.
- **Compilation:** nothing was built. By search, no use of the old property name remains.
- **App Store Connect:** labels and metadata were not looked at. I did not read `Catalogue.swift`, `CatalogueView.swift`, `AddBookView.swift`, `AppLock.swift`, `Keychain.swift` or `Streak.swift`, beyond a search for the names involved.

This is not only a rename. `Note` is `Codable` with no `CodingKeys`, so the property name is also the JSON key. That key is used in the library file, the daily backups and the server requests. One fix covers both findings.

## 1. P0: after the update, anyone with a note opens an empty library, and their backups with notes cannot be read
`ReadingList/Book.swift:21`, introduced, read

1. Version 1.4 wrote `library.json` with `"text"` in each note. The new build requires `"body"`, so one old note makes the decode of the whole file throw (`Library.swift:136`).
2. `Library.init` treats this as damage. It renames the file to `library.json.damaged-<UUID>` and starts empty (`Library.swift:27-31`). All books and notes disappear from the app, and nothing in the app reads the renamed file again.
3. The screen says "Your library could not be read. Go back to a backup in Settings." Every backup that contains a note fails the same way (`Backups.swift:32`), with "This backup cannot be read."
4. The nightly job then backs up the new, nearly empty library and keeps only the newest 14 files (`Nightly.swift:18-19`). After 14 successful nightly backups on different days, all the old ones are deleted.
5. For someone signed in, sync does not bring the library back if the server still returns `"text"` (finding 2).

The renamed file stays on the phone, but only a later release with recovery code could use it. People with no notes are unaffected, so a quick test on a fresh install looks fine.

Fix: keep the stored key and rename only the Swift property, inside `Note`:

```swift
private enum CodingKeys: String, CodingKey {
    case id, bookID, page, changedAt
    case body = "text"   // the key in saved files, backups and the API
}
```

If a build with the `body` key has already reached testers, it also needs a custom `init(from:)` that accepts both keys, and recovery of their `damaged-` files.

[R?] 2.1: a reviewer who updates from 1.4 with a note in the library sees the loss. Whether they test the update path is up to App Review.

## 2. P1: sync breaks for accounts with notes, on this version or on devices still running 1.4
`ReadingList/Book.swift:21`, through `API.swift:19` and `API.swift:27`, introduced, read

The app now sends notes with `"body"` and expects `"body"` back. No server change comes with this diff, and each possible server behaviour breaks something:

- **It still returns `"text"` for existing notes:** `library(token:)` throws on the first one. Nothing is merged, books included, and Settings shows "The last sync did not finish" on every run. A new phone signing in gets an empty library.
- **It rejects the new key:** the first unsent note fails on every run, so later notes are never sent and nothing is fetched.
- **It ignores the new key:** the note is marked as sent although its text never reached the server.
- **It stores and returns what it gets:** devices still on 1.4 cannot decode the `"body"` notes, so their sync fails.

Fix: the `CodingKeys` in finding 1 keep the requests exactly as they were. Changing the API's own name for the field would be a separate, versioned change with the server.

[R?] 2.1: if the demo account has notes, sync fails for the reviewer. One sign-in against the real server with that account would settle it.

## Smaller points
- P3 `ReadingListTests/LibraryTests.swift:10`: no test decodes a note in the 1.4 format, so the suite can pass with this data loss in it. The existing tests only save and reload a book, and the backup tests use an empty `Snapshot()`. Add a fixed 1.4 JSON string with a note and load it through both `Library(file:)` and `Backups.read`. Also check that an encoded note still has the key `text`.
- older, `ReadingList/Nightly.swift:18`: the nightly job also rotates backups when the library started empty after a failed read, so any unreadable file eventually pushes out the good backups. Skipping the deletion while `library.startedEmpty` is true would help until the next launch. A lasting fix needs a stored flag.

## Held
The remaining uses held on the paths I traced: the list row, the editor binding, the new-note route and the widget file, which holds no notes. The diff adds no view structure to the launch path and no new data collection.
