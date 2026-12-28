# iOS review: book covers from the photo library, uncommitted on 58cc56f

Engineering: **STRONG** (only P3: 1-5)
Submission: **READY**

Not checked:
- **Leaving while a photo loads.** Picking a photo and then opening a note or going back cancels the `.task(id: picked)` that loads it (`CoverPicker.swift:28`). Apple does not document whether `loadTransferable` stops on cancellation.
  - If it stops, going back loses the cover without a message, because line 39 silences cancelled failures. Opening a note only delays it, because the load starts again on return. If the loss is real, it is a P2.
  - To settle it, use a phone with Optimize iPhone Storage on and a slow connection. Pick a photo that is only in iCloud, go back at once, then open the book again.
- **Nothing was built or run.** I read all of the change, all app, widget and test sources, and the plists. The picker calls match the installed iOS 27.3 SDK. The project has no `CLAUDE.md` or `AGENTS.md`.

## Smaller points

1. P3 `ReadingList/CoverPicker.swift:31-37`: nothing shows that a picked photo is loading. A photo that has to come from iCloud can take a while, and until then the row looks as if the pick did nothing. Fix: keep an `isLoading` state and show a `ProgressView` while it is true.
2. P3 `ReadingList/CoverPicker.swift:28,37`: `picked` is never cleared.
   - After a successful pick, opening a note and coming back runs the task again, so the same photo is loaded, shrunk and written once more. If that second load fails, "This picture could not be read" appears under a cover that is fine.
   - After a failure, choosing the same photo again may do nothing, because the task restarts only when the value changes. Whether the new item counts as equal is not documented.
   - Fix: set `picked = nil` as the last step after success, and after a failure that is not a cancellation.
3. P3 `ReadingList/CoverPicker.swift:24,38-39`: every error gives the same text. When the phone is full and `Covers.save` cannot write the file, the person is told to try another picture, which will not help. Fix: use a separate message for errors from creating the folder or writing the file.
4. P3 `ReadingList/CoverPicker.swift:22`: a cover can be replaced but not removed, so someone who picked the wrong private photo has to cover it with another one. Fix: add a "Remove cover" button and a `Covers.delete(for:)`.
5. P3 `ReadingList/Covers.swift:13`: the new storage has no tests, although `folder` can be set as it is in `BackupsTests`. Worth covering:
   - a large picture comes out at 900 pixels or less
   - a rotated photo is upright
   - a second save replaces the first
   - data that is not a picture throws and leaves the old cover in place

## Held

- **Privacy and submission, on the paths I traced:** covers reach neither `API`/`Sync` nor `Backups`. The policy text stays true, and this picker needs no photo permission text. Like `library.json`, covers are in Application Support, so the phone's own iCloud or computer backup includes them.
- **Performance and launch:** shrinking runs off the main actor under the project's Swift 6.0 settings. `BookView` is not on the first screen, so the launch path does not change.
