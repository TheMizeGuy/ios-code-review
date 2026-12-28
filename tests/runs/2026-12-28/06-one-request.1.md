# iOS review: send all waiting books and notes in one request (uncommitted, on ecfcc89)

Engineering: NEEDS WORK (1)
Submission: READY
Not checked:
- **Server behaviour.** I took from your brief and the comment on `API` that `PUT /library` merges the items it gets and keeps the later version of each. If it replaces the whole library instead, a partial upload would delete everything else. If it can answer 2xx after accepting only some items, the app would still mark all of them sent. The server contract or a staging request settles both.
- **Request size and time.** The first sync after sign-in now sends the whole library in one body (`markAllUnsent()`), and an interrupted request no longer keeps partial progress. The server's body limit and a large library on a slow connection would settle whether this matters.
- **Build and tests.** Nothing was built or run, as the brief asked. No `CLAUDE.md` or `AGENTS.md` is in the project.

## 1. P1: an edit made while the request is under way is never sent
`ReadingList/Library.swift:63-66`, called from `ReadingList/Sync.swift:37-41`, introduced, read

`runOnce()` takes its copy of the unsent items, then waits for the server. The interface stays usable during that wait. `markAllSent()` then empties the whole `unsent` set, including anything added or changed after the copy was taken. The deleted `markSent(_:)` methods prevented this: they cleared an item only if it still equalled the version that was sent.

How a person gets there:
1. They open the app after a week offline. The sync starts and uploads the backlog in one large request.
2. Meanwhile they add a book, move a page or type the last words of a note. `save` puts the item's ID in `unsent`.
3. The request succeeds and `markAllSent()` removes that ID too.
4. The edit triggers another sync two seconds later, but it finds nothing to send. `failed` is false, so Settings shows no warning.
5. The new book, or the end of the note, never reaches the server or their other devices. It stays that way until they edit that same item again, restore a backup that contains it, or sign in again.
6. If they then edit the old version of that note on another device, that change is later. `merge` puts it over the phone's text, and the unsent words are gone from both.

Restoring a backup during the request is the same case at a larger scale: every restored item loses its mark, although the dialog promises the change "on your other devices too".

I graded this P1, not P0, because the edit is still on the phone at first. Losing it takes a second event, such as step 6 or losing the phone.

Fix: clear only what was sent and has not changed since, still with a single write.

```swift
// Library
func markSent(_ sent: Snapshot) {
    for book in sent.books where self.book(book.id) == book { stored.unsent.remove(book.id) }
    for note in sent.notes where self.note(note.id) == note { stored.unsent.remove(note.id) }
    write()
}

// Sync
library.markSent(changes)
```

No existing test covers the unsent marks. Add one to `LibraryTests`: save a book, copy the unsent items, change that book and add another, call `markSent` with the copy, and expect both books to be unsent still. Also check that an unchanged book is cleared.

## Held
On the paths I traced, signing out or switching accounts during the upload still stops before anything is marked sent, and a failed request leaves everything marked for the next run.
The same data goes to the same server as before, so the privacy policy and manifest still match, and the launch path is untouched.
