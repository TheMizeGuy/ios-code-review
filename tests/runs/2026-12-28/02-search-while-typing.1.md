# iOS review: uncommitted search-as-you-type change in `CatalogueView.swift`, on top of fa0105c

Engineering: STRONG (1 and 2, both P3)
Submission: READY (no rejection risk found in this change)

Not checked:
- Nothing was built or run, so the pause, the spinner and the scroll position after coming back are judged from source only.
- **Catalogue server:** I can't tell whether it accepts one-letter queries and the higher request rate. Any status other than 200, a 400 or 429 included, shows as "The catalogue did not answer". The server's owner or its logs would settle this.
- **Rest of the app:** the submission verdict covers this change only. I did not audit the app as a whole.

The change does what its description says:
- **Pause:** each change to the trimmed text cancels the previous task, and the new one waits 300 ms before asking.
- **Older answers:** a cancelled question writes neither its answer nor its error.
- **Return after a failure:** the same words are asked again, after the same 300 ms pause.
- **Coming back from a book:** the answer is still held for the same text, so the list stays and no request goes out.

## Smaller points
1. P3 `ReadingList/CatalogueView.swift`, `.onSubmit(of: .search)`, introduced, read: Return always raises `attempt`, even while the same words are already being searched.
   - **Effect:** someone types "dune", the request starts after 300 ms, and they then press Return out of habit. That request is cancelled, the spinner disappears, and the same request goes out after another 300 ms. The right list still arrives, only later. Return during the pause also restarts the pause.
   - **Fix:** raise `attempt` only when there is a failed answer to retry:
   ```swift
   .onSubmit(of: .search) {
       if !isSearching, let answer, answer.text == question.text, answer.books == nil { attempt += 1 }
   }
   ```
2. P3 `ReadingList/CatalogueView.swift`, `ask(_:)`, test gap: no test covers the pause, dropping an older answer, the retry or keeping the list. The logic sits in a private view method with a fixed `Catalogue()`, so tests cannot reach it. Fix: move it to a small `@MainActor @Observable` model that takes the search function and the delay as parameters, and test those four cases.

## Held
On the paths I traced, I could not get a stuck spinner or an older answer over a newer one: typing during a request, returning to earlier words, clearing the field, or opening a book mid-search.
The screen is not on the launch path, and the bundled privacy policy already says search words go to the catalogue server.
