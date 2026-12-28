# iOS review: search the catalogue while typing, uncommitted change on fa0105c

Engineering: **STRONG** (1, P3 only)
Submission: **READY** (no rejection cause found in this change)

Not checked:
- Nothing was compiled or run. The conclusions rest on reading the code and on SwiftUI's documented `.task(id:)` behaviour: it cancels when the id changes or the view disappears, and starts again when the view reappears.
- The submission verdict covers this change, not a full audit of the app, its App Store Connect data or the widget.
- No test covers the pause or the dropping of older answers. That logic sits in private view code, and the old search had no tests either.
- The project has no `CLAUDE.md` or `AGENTS.md`, so only the default checks applied.

## Smaller points

- **1. P3** `ReadingList/CatalogueView.swift:50`, introduced, read: Return restarts a search that is already under way.
  - **What happens:** Return always raises `attempt`, which changes the task's id. If someone types "dune", waits for the spinner and then taps Search, the running request is cancelled. The app waits another 300 ms and sends the same words again. On a slow connection this can roughly double the wait. The right results still arrive.
  - **Fix:** leave a running request alone with `.onSubmit(of: .search) { if !isSearching { attempt += 1 } }`. Asking again after a failure still works, because `isSearching` is false by then.

## Held

- **Search behaviour, held on the paths I traced:** older answers and errors are dropped after cancellation, and the spinner does not stick after new typing or leaving mid-search. Return retries after a failure, and coming back from a book keeps the list.
- **Submission side:** `PrivacyPolicy.txt` already says that search words go to the catalogue server, and the endpoint is unchanged. `CatalogueView` is only reached by navigation, so it is not on the launch path.
