# iOS review: rename `Note.text` to `Note.body`, uncommitted on ec7fc1c

**Engineering:** NEEDS WORK (1)
**Submission:** FIX BEFORE SUBMITTING (1)

**Not checked:**
- **Compilation:** I read the code only. I found no leftover use of the old property.
- **Server:** its code isn't here, so I don't know what it does with a note that has `body` instead of `text`. I assume it still uses 1.4's `text`.
- **Rest of the app:** I reviewed the change and what depends on it, not the whole app's readiness for submission.

## 1. P0: After the update, anyone with a saved note opens an empty library, and backups containing notes can't be read
`ReadingList/Book.swift:21`, introduced, read

`Note` is `Codable` with no `CodingKeys`, so the property name is also the JSON key. The rename therefore changes the library file, the daily backups and the server format. Version 1.4 wrote `"text"`. The new code requires `"body"`, and one note without it makes the whole decode fail, books included.

What someone with at least one note sees after updating from 1.4:

1. **Empty library:** `Library.init` (`Library.swift:24-32`) fails to decode `library.json`, renames it to `damaged-<UUID>` and starts empty. The screen says "Your library could not be read. Go back to a backup in Settings."
2. **Backups fail:** every backup that contains a note fails the same way (`Backups.swift:32`), with "This backup cannot be read." Only backups from before their first note still open.
3. **Sync doesn't help:** if the server returns notes as 1.4 sent them, `API.library` (`API.swift:19`) can't decode them either. Settings shows "The last sync did not finish" and the library stays empty. A fresh install signed in to such an account fails too.
4. **Old backups disappear:** `Nightly.run` keeps saving the new, nearly empty library. After 14 such daily backups, all the old ones are deleted (`Nightly.swift:18-19`). The original data then survives on the phone only in the `damaged-` file, which the app can't open. Changes that were never synced exist nowhere else.

New notes are also sent with `body`:
- If the server rejects that, `Sync.runOnce` stops at the first unsent note on every run and never reaches the download.
- If the server stores and returns it unchanged, devices still on 1.4 can't decode the library and their sync fails.

**Fix:** keep the new Swift name and the old JSON key. This covers the file, the backups and the server format:

```swift
struct Note: Codable, Identifiable, Hashable, Sendable {
    // properties as they are now

    /// "text" is the key in saved libraries, backups and the API.
    private enum CodingKeys: String, CodingKey {
        case id, bookID, page, body = "text", changedAt
    }
}
```

If a build without this fix has already reached anyone, including testers, two more things are needed. Decoding must also accept `body`, and the `damaged-` file must be recovered.

[R?] 2.1(a): an update over 1.4 data, or a review account whose server library has notes, shows an empty library and a failed sync. A clean install without an account is unaffected. Signing in to the review account with this build, and checking what `GET /library` returns, would settle it.

## Smaller points
- **P3** `ReadingListTests/LibraryTests.swift`, `BackupsTests.swift`: no test saves or loads a note, so the suite can pass with this bug. Add tests that load a literal 1.4 `library.json` and a 1.4 backup, each with a `"text"` note, and check that an encoded note still uses `"text"`. A save-and-reload test alone would not catch this.
- **P2, `older`** `ReadingList/Nightly.swift:18-19`: after any unreadable library file, nightly backups of the replacement library push out the good ones. Pause the deletion while `library.startedEmpty` is true, and remember that across launches.

## Held
The renamed uses in `BookView` and `NoteEditor` are consistent. The widget file holds only a title and a percentage, routes aren't saved to disk, and the change adds nothing to the launch view structure.
