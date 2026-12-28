# iOS review: send everything that waits in one request (uncommitted, on 9b16b06)

Engineering: **NEEDS WORK** (1)
Submission: **READY** for what this change touches. Nothing in it is a rejection cause, but finding 1 should be fixed before release.

Not checked:
- **What the server does with `PUT /library`.** Reading the server's contract, or one call against staging, would settle these:
  - It has to merge a partial library. If it replaces the library, as `PUT` often means, a phone sending one changed book would wipe the rest of the account.
  - It must not report rejected items inside a 2xx answer. `API.put` throws the body away, so the app would mark those items as sent.
  - It has to accept the largest body. `markAllUnsent()` makes the first sync after every sign-in send the whole library.
  - The old `books/{id}` and `notes/{id}` endpoints have to stay up while version 1.4 is in use.
- **Building and testing.** Nothing was built or run, as the brief asked.

## 1. P0: A change made while the request is running is never sent, and can later be lost
`ReadingList/Library.swift:63-66`, called from `ReadingList/Sync.swift:37-41`, introduced, read

`runOnce()` copies the unsent books and notes, then waits for `api.put`. The main actor is free during that wait, so the person can keep typing or add a book. `save` puts the new change in `stored.unsent`, and `markAllSent()` then empties the whole set, including that change. The removed `markSent` methods prevented this: they cleared an item only if it was still equal to the one sent.

The upload starts two seconds after the last change and whenever the app becomes active, so people will often be editing during it. One large request after a week offline also makes the window longer than a single small one.

1. The person writes a note on the iPhone and pauses for two seconds. The upload starts.
2. They finish the note while it runs. The answer arrives, and the finished note is no longer marked as unsent.
3. The edit triggers another sync, but that sync finds nothing to send. Settings shows no failure. The server and the iPad keep the unfinished note.
4. Later they edit that note on the iPad. Its version has the later `changedAt`, so `merge` on the iPhone replaces the finished note. The text is gone from the library.

A book added during the upload is also never sent, so it is missing on other devices and lost if this phone is lost. Only editing the same item again, restoring a backup that contains it, or signing in again marks it as unsent.

Fix: clear only what was sent and has not changed since, still with a single write. Call it as `library.markSent(changes)` in `Sync.swift:41`:

```swift
func markSent(_ sent: Snapshot) {
    for item in sent.books where book(item.id) == item { stored.unsent.remove(item.id) }
    for item in sent.notes where note(item.id) == item { stored.unsent.remove(item.id) }
    write()
}
```

## Smaller points
- P3 `ReadingListTests/LibraryTests.swift`: no test covers marking items as sent, so the suite cannot catch finding 1. Add one that saves a book, takes the snapshot, saves the book again and adds another, then marks the snapshot as sent. Both books must still be in `unsentBooks`.

## Held
On the paths I traced, signing out or switching accounts during the upload still stops before anything is marked as sent, and a failed request leaves everything marked for the next run.
The same data goes to the same server as before, so the privacy policy and manifest need no change for this.
