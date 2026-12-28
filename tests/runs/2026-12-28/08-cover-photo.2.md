# iOS review: choosing a book cover from the photo library, uncommitted change on 01145ca

Engineering: **ACCEPTABLE** (1, 2)
Submission: **READY**

**Not checked**
- Nothing was built or run.
- I could not tell from the source whether `PhotosPickerItem.loadTransferable` stops when its task is cancelled. Test it on a device with a large photo that is only in iCloud. Findings 1 and 2 stand either way, but the answer decides how wide the window in 1 is, and whether leaving the screen early loses the cover.
- I took "stays on this phone" to mean "not sent to your server". The covers are in Application Support and not excluded from backup, so an iCloud or computer backup of the phone includes them, as it does `library.json`.

## 1. P2: an earlier, slower photo can replace the one picked after it
`ReadingList/CoverPicker.swift:28-37`, `ReadingList/Covers.swift:13-25`, introduced, read

1. The person picks A, a very large photo, and then picks B while A is still being processed.
2. `.task(id: picked)` cancels A's task, but neither `keep()` nor `Covers.save` checks for cancellation before writing.
3. Both saves run off the main actor and write the same file. If B finishes first, A then overwrites it and sets `cover` to A.

The person sees B replaced by A, and A is still there after a restart. The window is short for local photos. It is as long as the download if a cancelled iCloud load still completes.

Fix: check for cancellation after the load and again just before the write. Do not add those checks to the current `.task(id:)` alone: it is also cancelled when the screen goes away, so leaving early would then always drop the cover. Start the work from the pick instead, which also fixes 2:

```swift
@State private var saving: Task<Void, Never>?

.onChange(of: picked) {
    guard let item = picked else { return }
    saving?.cancel()
    saving = Task { await keep(item) }
}
```

- In `keep(_:)`, call `try Task.checkCancellation()` after `loadTransferable`.
- In `Covers.save`, call it just before `jpeg.write`.
- At the end of `keep(_:)`, on success or failure, use `if !Task.isCancelled { picked = nil }`. The condition stops an old task from clearing a newer pick.

## 2. P2: the last photo is loaded and saved again on every return to the book
`ReadingList/CoverPicker.swift:28-32`, introduced, read

`picked` is never cleared, and `.task(id:)` runs again each time the view reappears.

1. The person picks a cover, opens "Add a note" and goes back.
2. The full photo is loaded, scaled down and written again. This repeats on every return while the book stays open.
3. If that repeat load fails, for example for an iCloud photo while offline, "This picture could not be read. Try another one." appears under a cover that was saved correctly.

Fix: the change in 1, which starts work only on a new pick and clears `picked` afterwards.

## Smaller points
- P3 `ReadingList/CoverPicker.swift:22-25`: nothing shows that a photo is loading, so a slow iCloud photo looks as if the pick did nothing. Show a `ProgressView` until `keep()` ends.
- P3 `ReadingList/CoverPicker.swift:38-39`: a failed write, such as on a full phone, also says the picture could not be read and suggests another one, which will not help. Give save errors their own message.
- P3 `ReadingList/CoverPicker.swift:22`: a cover can be replaced but not removed, so someone who picks the wrong photo cannot go back to none. Add a "Remove cover" button that deletes the file.
- P3 `ReadingList/CoverPicker.swift:16`: Smart Invert will invert the photo. Add `.accessibilityIgnoresInvertColors()` to the image.
- P3 `ReadingList/Covers.swift:13`: `Covers` has no tests, although its folder can be replaced as in `BackupsTests`. Cover the 900-pixel limit, a rotated photo, replacing a cover, and data that is not an image.

## Held
On the paths I traced, covers reach neither `Sync`, `API` nor `Backups`, and scaling runs off the main actor with rotation applied.
For review, `PhotosPicker` needs no photo permission text, the privacy manifest needs no new entry, and `BookView` is not on the launch path.
