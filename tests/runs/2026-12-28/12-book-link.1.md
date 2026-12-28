# iOS review: open a book from a link (uncommitted change on 022554c)

Engineering: **STRONG** (only P3: 1, 2 and 3)
Submission: **READY** (this change adds no rejection cause)

Not checked:
- **Link in other apps:** reading cannot show whether Reminders accepts a `readinglist://` link from the share sheet and makes it tappable there. Some apps make only `https` links tappable. Try it once on a device, from the share button to a tap in Reminders.
- **Launch crash from stack use:** the project has no check for this. I filed no `[R?]`, because the new toolbar is in `BookView`, which is pushed after the first screen and is not part of it. A cold launch from a link is the closest case; an optimized launch on a cut stack would settle it.
- **App icon:** this checkout has no asset catalog or app icon (older). If that is also true of the real project, the upload would probably be refused. The build output would show it.

## Smaller points

1. **P3 `ReadingList/BookView.swift:24`: the share sheet does not name the book.** `ShareLink` gets only the URL. Apple's `ShareLink` page says the system then builds the preview from the link's web metadata, and a `readinglist://` address has none. The person probably sees a generic link with no title.
   Fix: add `subject: Text(book.title), preview: SharePreview(book.title)`. The installed SDK has this initializer.

2. **P3 `ReadingList/RootView.swift:106` and `ReadingList/BookView.swift:27`: the message for an unknown book can now be wrong.** Both the share button and "other apps" can take a link to a phone that never had the book, such as a friend's or a second device that is not synced. It then says "This book is no longer on this phone".
   Fix: in `BookView.swift:27`, use "This book is not on this phone". The `Missing` view itself needs no change.

3. **P3 `ReadingListTests/RouterTests.swift:20`: no test covers a book link with a bad or missing id.** The code ignores such a link correctly.
   Fix: add `readinglist://book` and `readinglist://book/nonsense` to `ignoresOtherLinks`.

## Held
On the paths I traced, these held: a link opened while the app is locked stays behind the lock screen, a malformed id leaves the current screen alone, and the force-unwrapped URL is always valid.
Book ids survive sync and backup restore, the URL scheme is already registered, and a missing book appears once sync brings it in.
