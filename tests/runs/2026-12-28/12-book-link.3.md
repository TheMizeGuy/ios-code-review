# iOS review: open and share a book by link, uncommitted change on c2a92a0

Engineering: **STRONG** (P3 only)
Submission: **READY** (no rejection cause in the change)

Not checked:
- **How other apps treat the link.** I did not check whether Reminders, Messages and Notes accept a `readinglist://` link from the share sheet and keep it tappable. That is up to each app. Sharing a book to each one from a device and tapping the result settles it, and it's worth doing because reminders are the purpose of the feature.
- **App Store Connect.** I did not see the metadata or privacy labels.
- **Builds and tests.** None were run, as the brief asks. The repository has no `CLAUDE.md` or `AGENTS.md`, so I used the default checks.

## Smaller points

- **P3 `ReadingList/BookView.swift:27`: the message is wrong for a shared link.** Book IDs exist only in one person's library.
  - Someone else who has the app, or your own second device before it syncs, sees "This book is no longer on this phone" about a book that was never there. The app has no way to delete a book, so until now this screen was hardly reachable.
  - Fix: use wording that covers both cases, such as "This book is not on this phone".
- **P3 `ReadingList/BookView.swift:24`: the shared item doesn't say which book it is.** The share passes only `readinglist://book/<UUID>`, with no title.
  - Fix: add `subject: Text(book.title), message: Text(book.title)`. Each receiving app decides whether it uses them.
- **P3 `ReadingList/Router.swift:27`: opening a book link discards a half-filled "Add a book" form without asking.** The link replaces the whole navigation path, and the form's fields live only in that screen until Save. The existing `add` link replaces the path too, so this adds a second way to lose the input.
  - Fix: when the top route is `.add`, append the book instead, so Back returns to the form.

## Held

Held on the paths I traced: a link opened while the app is locked stays behind the lock screen, and going from one book straight to another rebuilds the screen (`.id($0)` in `RootView`). A malformed ID is ignored, the forced URL unwrap only ever gets a UUID, notes are saved letter by letter so a link loses none, and the scheme is already registered in `Info.plist`.
