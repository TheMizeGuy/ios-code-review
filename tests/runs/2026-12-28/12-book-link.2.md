# iOS review: open a book from a link, uncommitted change on 09e91f4

Engineering: **STRONG** (only P3s: 1, 2, 3)
Submission: **READY** (no rejection cause found in the change)

Not checked:
- **Link handling in other apps:** I could not tell from source whether Reminders, Messages and similar apps keep a shared `readinglist://` link tappable. The feature depends on this. To settle it, share a book to Reminders on a device and tap the result.
- **Launch-path stack use:** I filed nothing. The new toolbar is in `BookView`, a pushed screen and not part of the first screen (`LibraryView`). The navigation path is not saved, so `BookView` is not restored at launch either. I assumed a link that starts the app pushes the book after the first frame. An optimized launch from a link, with the main thread's stack cut to device size, would confirm it.
- **Rest of the app:** I read all of the source, but judged only this change for submission. Nothing was built or run.

## Smaller points

1. **P3 `ReadingList/Router.swift:27`: a book link discards a half-filled "Add a book" form.**
   - Someone types a title and author, switches to Reminders and taps a book link. `path = [.book(id)]` removes the form, and its text exists only in that view's `@State`.
   - The `add` link already replaces the path this way. Links from reminders make the interruption more likely.
   - Fix: when `path.last` is `.add`, use `path.append(.book(id))` so that Back returns to the form. Otherwise replace the path as now.

2. **P3 `ReadingList/BookView.swift:27`: the message for an unknown book can now be wrong.**
   - "This book is no longer on this phone" also appears when the book was never there. Examples are a link sent by another person, or one opened on a second device before it has synced.
   - Fix: use "This book is not on this phone". If the book arrives through sync while the screen is open, the view updates by itself.

3. **P3 `ReadingListTests/RouterTests.swift:20`: no test covers a malformed book link.**
   - The guard at `Router.swift:26` handles it correctly, but nothing pins that.
   - Fix: add `readinglist://book/not-an-id` and `readinglist://book` to `ignoresOtherLinks`, which expects an empty path.

## Held
On the paths I traced, a link opened while the app is locked stays behind the lock screen, and a link to a second book replaces the first through `.id($0)`.
The scheme is registered in `Info.plist`, the shared URL parses back to the same ID, and opening a book link changes no stored data.
