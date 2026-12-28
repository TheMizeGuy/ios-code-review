# iOS review: search-as-you-type in `CatalogueView.swift`, uncommitted on a63b940

Engineering: STRONG (one P3)
Submission: READY (no rejection risk found in this change; I did not audit the rest of the app)

Not checked:
- **Runtime behaviour:** this was a source-only review. I relied on SwiftUI's documented `.task(id:)` behaviour: it cancels when the id changes or the view disappears, and runs again on return. No test covers the pause, the dropped answer or the return from a book.
- **Server load:** I can't tell from the code whether the catalogue server copes with the extra traffic. Every pause of 300 ms now sends a request, including for a single letter. The server's rate limits and response size for a one-letter query would settle it.

**Does it do what the brief says?** Yes, on the paths I traced:
- **300 ms pause:** each change to the trimmed text cancels the previous task, and the new one sleeps before it asks.
- **Older answers dropped:** cancellation is checked after the network call and in the `catch`, so a cancelled task changes neither the list nor the spinner.
- **Return after a failure:** `attempt` changes the task id, and only a successful answer skips the request, so it asks again.
- **Coming back from a book:** the task runs again, finds a successful answer for the same text and keeps the list.

## Smaller points
- P3 `ReadingList/CatalogueView.swift:50`, introduced, read: Return during a running search makes that search slower.
  - **Cause:** the new `attempt` cancels the request already in flight for the same words, hides the spinner, waits another 300 ms and starts over. Someone who types "dune", pauses, then presses Return out of habit loses the time already spent. Return right after typing also waits the full 300 ms, where it used to search at once.
  - **Fix:** use `.onSubmit(of: .search) { if !isSearching { attempt += 1 } }`. If Return should also be immediate, skip the sleep when `attempt` is what changed.

## Held
Held on the paths I traced: leaving for a book mid-request (the leftover spinner flag is reset on return), and going back to the previous words while a newer request runs.
The bundled privacy policy already says search words go to the catalogue server, and the change adds no new kind of data or endpoint.
