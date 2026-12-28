# iOS review: send all unsent books and notes in one request (uncommitted, on 36eed1b)

Engineering: **NEEDS WORK** (1)
Submission: **READY**

Not checked:
- **Merge or replace:** the server is not in this checkout. `PUT /library` must merge the partial list by id and keep the later version of each item. If it replaces the library instead, sending one changed book would erase the rest of the account. The brief ("takes them together") and the comment at `API.swift:3` suggest it merges.
- **Partial success:** the app ignores the response body and treats any 2xx as "all stored". If the server can accept some items and refuse others, the refused ones would be marked as sent. The endpoint's contract settles this.
- **Request size:** signing in marks the whole library unsent, so the first request carries all of it. If the server's size limit is below that, every sync fails with nothing sent. The server's limit and the largest real library settle this.
- **Nothing was run:** this was a review from source only.

## 1. P1: a change made while the request is running never reaches the server
`ReadingList/Sync.swift:37-41`, `ReadingList/Library.swift:63-66`, introduced, read

`runOnce()` copies the unsent items and then waits at `api.put`. The main actor is free during that wait, so the person can keep editing. When the request returns, `markAllSent()` empties the whole `unsent` set, including ids that were added or changed after the copy. The removed `markSent` methods prevented this by clearing an item only if it still equalled what was sent.

How a person reaches it:
1. They type in a note and pause for two seconds. `RootView` starts a sync, which sends the note as it is.
2. While the request is running they type the last sentence. `Library.save` stores it and inserts the note's id into `unsent`, where it already is.
3. The request succeeds and `markAllSent()` removes the id.
4. The edit also asks for another sync, but that run finds nothing unsent and sends nothing. `failed` is false, so Settings shows no warning.

The last sentence now exists only on this phone. Other devices keep the old text, and if the phone is lost or the app deleted, the sentence is gone. It stays that way until the same note is edited again or the person signs in again.

Two other actions lose data the same way:
- A book added during the request never reaches the server at all.
- A backup restored during the request stays on this phone, although the dialog promises the change "on your other devices too".

One large request on a slow connection, as after a week offline, keeps this window open longer.

Fix: clear only what was sent and has not changed since, with one write for the batch. In `Library`, replace `markAllSent()`:

```swift
func markSent(_ sent: Snapshot) {
    for item in sent.books where book(item.id) == item { stored.unsent.remove(item.id) }
    for item in sent.notes where note(item.id) == item { stored.unsent.remove(item.id) }
    write()
}
```

In `Sync.runOnce()`, call `library.markSent(changes)`. An item edited during the request stays marked, and the follow-up sync sends it.

## Smaller points
- P3 `ReadingListTests/LibraryTests.swift`: no test covers marking items as sent, so the suite cannot catch finding 1. Add one that saves a book, copies the unsent items, saves a change to that book and a new book, marks the copy as sent, and expects both books to be unsent still.

## Held
Signing out or switching accounts during the request held on the paths I traced: the token check still runs before anything is marked or merged. The change sends the same data to the same server, so the privacy policy and manifest still match, and it adds nothing to the launch view tree.
