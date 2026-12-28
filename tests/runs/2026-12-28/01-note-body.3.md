# iOS review: rename `Note.text` to `Note.body`, uncommitted on ec7fc1c

Engineering: **NEEDS WORK** (1, 2)
Submission: **FIX BEFORE SUBMITTING** (2)

Not checked:
- **Server contract:** the server's code and API description are not in this checkout. What it does with a note sent as `body` is open. I assume it returns notes in the shape 1.4 sent them.
- **Runtime:** nothing was built or run, as the brief asks. Everything below comes from reading.

The Swift rename is complete, and no use of the old name is left. But `Note` is `Codable` with no `CodingKeys`, so the property name is also the JSON key. That key is used in the library file, the daily backups and the server API. The change is therefore a format change without a migration, not only a rename.

## 1. P0: After the update, anyone with at least one note opens an empty library, and their backups cannot be read
`ReadingList/Book.swift:21`, introduced, read

1. Version 1.4 wrote each note to `library.json` with the key `text`. The new build requires `body`, so one old note makes decoding the whole file throw, books included.
2. `Library.init` (`Library.swift:27-31`) treats that as damage. It renames the file to `library.json.damaged-<UUID>` and starts empty. No code reads that file again, and the list of unsent changes is lost with it.
3. The screen says "Your library could not be read. Go back to a backup in Settings." Backups use the same `Note` type (`Backups.swift:32`), so every backup containing a note fails with "This backup cannot be read."
4. If nothing is saved before the next launch, `library.json` does not exist and `load` returns an empty library without an error. The hint is gone, and the screen says only "Add the one you are reading."
5. Each nightly run backs up the new, near-empty library and keeps the newest 14 files (`Nightly.swift:18-19`). After 14 nights with a run, all the old backups are deleted.

Signing in does not bring the data back, because of finding 2. A later corrected build would not restore it by itself either, since the original file has been moved aside.

Fix: keep the stored key and rename only the Swift property.

```swift
struct Note: Codable, Identifiable, Hashable, Sendable {
    // "text" is the key in library.json, in the backups and on the server.
    private enum CodingKeys: String, CodingKey {
        case id, bookID, page, body = "text", changedAt
    }
    // properties as in the change
}
```

This also fixes finding 2. If a build with the `body` key has already reached testers, the decoder must accept both keys.

## 2. P1: Sync stops working for accounts that have notes
`ReadingList/Book.swift:21`, reached through `API.swift:19` and `API.swift:27`, introduced, read

- **Receiving:** `GET library` decodes into the same `Note`. One note stored by 1.4 comes back with `text`, and the whole answer fails to decode, books included. `merge` never runs, and Settings shows "The last sync did not finish" on every sync. This also hits a new phone or a reinstall that signs in to an existing account.
- **Sending:** `PUT notes/<id>` now sends `body` to the same `/v1` address.
  - If the server rejects it, `Sync.swift:42-46` stops at that note on every run and never reaches the download.
  - If the server stores it as sent, devices still on 1.4 can no longer decode the library, so their sync breaks too.

Fix: the `CodingKeys` in finding 1. If the API should also say `body`, that needs a separate change agreed with the server, one that still serves 1.4.

[R?] 2.1: a review account that already has notes would show a sync that never finishes. Signing in to such an account with this build, against the real server, would settle it.

## Smaller points
- P3 `ReadingListTests/LibraryTests.swift:10`: no test encodes or decodes a note, so the current tests cannot catch this. Add one that loads a literal 1.4 `library.json` containing a note with `text`, and the same for a backup. A round trip through the current type would pass with the bug in place.
- older `ReadingList/Nightly.swift:18-19`: after any failed load, the nightly run backs up the empty library and rotates out the good backups. Skip the deletion while the library is a replacement for an unreadable one, and remember that state across launches.

## Held
The editor binding, the note row and the new-note route held on the paths I traced. The widget file does not contain notes, and the change adds no view structure to the launch path.
