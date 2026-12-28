# iOS review: choose a book cover from the photo library (uncommitted, on 07e1df0)

Engineering: **ACCEPTABLE** (1, 2)
Submission: **READY**

Not checked:
- Nothing was compiled or run.
- Whether `loadTransferable` stops promptly when its task is cancelled. Apple's page does not say. A device with an iCloud-only photo and a slow network would settle it. It affects finding 2 and the first smaller point.
- How the picker sheet looks over the lock screen when the app returns from the background with the app lock on. This needs a device.
- I read "not part of the backups" as the app's own daily backups. The covers sit in Application Support, like `library.json`, so an iCloud or computer backup of the phone does include them. If "stays on this phone" was meant to rule that out too, the folder needs `isExcludedFromBackup`. The cost is that covers are lost when moving to a new phone.

## 1. P2: The picked photo is loaded and saved again each time the row reappears, which can show a false error
`ReadingList/CoverPicker.swift:28-41`, introduced, read

`.task(id: picked)` runs when the id changes, and also every time the view appears. `picked` is never cleared, and `BookView` stays in the navigation stack while a note is open.

1. The person picks a photo and the cover is saved.
2. They delete the original from Photos, since the app has its copy.
3. They open a note and come back.
4. `keep()` loads the same item again and the load fails.
5. "This picture could not be read. Try another one." now stands under a cover that is fine.

Even when the load succeeds, every return repeats the full photo load, decode and file write.

Fix: clear the selection once an attempt has ended, but not when it was cancelled, because by then `picked` may hold a newer choice:

```swift
private func keep() async {
    guard let item = picked else { return }
    do {
        guard let data = try await item.loadTransferable(type: Data.self) else { throw CocoaError(.fileReadCorruptFile) }
        try Task.checkCancellation()
        try await covers.save(data, for: bookID)
        try Task.checkCancellation()
        cover = covers.image(for: bookID)
        failed = false
    } catch {
        if !Task.isCancelled { failed = true }
    }
    if !Task.isCancelled { picked = nil }
}
```

Clearing it also makes a retry of the same photo a real change of `picked` after a failure.

## 2. P2: A slow photo shows no sign of loading, and leaving the book can lose it silently
`ReadingList/CoverPicker.swift:14-28`, introduced, read; the loss depends on the cancellation behaviour under Not checked

1. The person picks a photo that is only in iCloud, on a slow connection.
2. The picker closes and the row looks the same as before, with no spinner or text.
3. They assume nothing happened, or that it is done, and go back to the library.
4. SwiftUI cancels the task. If the load honours that, no cover is saved. The `catch` stays quiet on cancellation, and the view that could have shown a message is gone.

Fix: show a `ProgressView("Loading the cover")` while an item is being loaded. With the fix for finding 1, `picked != nil` is that state. If the choice should survive leaving the screen, let an object that outlives the row, held in `AppModel`, own the load and save.

## Smaller points
- P3 `ReadingList/CoverPicker.swift:34-35`: there is no cancellation check between load and save. If a cancelled load of photo A still returns after photo B was saved, A overwrites B. The `checkCancellation()` after the load in finding 1 closes this.
- P3 `ReadingList/CoverPicker.swift:24,39`: every error says the picture could not be read and to try another. Apple's `PhotosPicker` page names an iCloud download without a network as a failure case, and a full disk also ends up here. Another picture may not help in either case. Use wording such as "The cover could not be saved. Check the connection and try again."
- P3 `ReadingList/CoverPicker.swift:22`: a cover can be replaced but not removed, so a wrongly picked private photo cannot simply be taken off. Add a "Remove cover" button and a delete function in `Covers`. Give the buttons in this row an explicit style such as `.borderless`, or a tap on the row may trigger both.
- P3 `ReadingList/CoverPicker.swift:16-20`: the cover is a photo, so add `.accessibilityIgnoresInvertColors()`. Otherwise Smart Invert shows it as a negative.
- P3 `ReadingList/PrivacyPolicy.txt:1`: the policy says books go to the server after sign-in and does not mention covers. Nothing in it becomes false, but one sentence would make it clear: "Covers you choose are not sent to our server."
- P3 `ReadingList/Covers.swift`: there are no tests, although `folder` can be replaced as in `Backups`. Worth testing: a large image comes out at 900 pixels or less, a rotated one is upright, unreadable data throws and leaves the old cover in place, and a second save replaces the first.

## Held
- **Privacy, on the paths I traced:** covers reach neither `API`, `Sync`, `Snapshot` nor `Backups`. `PhotosPicker` needs no photo-library purpose string, no new required-reason API is used, and only the redrawn thumbnail is stored, without the photo's location data.
- **Performance and launch:** under the project's Swift 6.0 settings, `save` does its decoding and writing off the main actor. The new row is only reached by opening a book, so it is not on the launch path.
