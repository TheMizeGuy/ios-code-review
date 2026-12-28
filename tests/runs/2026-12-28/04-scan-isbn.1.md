# iOS review: "Scan the ISBN from the back cover", uncommitted change on 692922d

Engineering: **NEEDS WORK** (1)
Submission: **WILL BE REJECTED** (1)

Not checked:
- **Nothing was built or run.** Whether the scanner starts reliably, reads real back covers, and stays stopped while the sheet closes needs a device with an A12 chip or later. `isSupported` hides the button on anything older.
- **Launch path.** `AddBookView` is not part of the first screen, `LibraryView`. It is a pushed destination behind its own view type, so the added `.sheet` does not deepen the root. I found no launch-stack check in the project. A cold start through `readinglist://add` does open this form early, and I did not measure that.

## 1. P0: The first tap on "Scan the barcode" crashes the app
`ReadingList/ISBNScanner.swift:20`, with the cause in `ReadingList/Info.plist`; introduced, read

The app now uses the camera, but `Info.plist` has no `NSCameraUsageDescription`. `project.yml` does not add one either: it points at this plist and sets no generated keys. A search of the whole project finds no `NSCamera` entry.

On any device that can scan:
1. The person opens "Add a book" and taps "Scan the barcode".
2. The sheet shows its `ProgressView`, whose task calls `AVCaptureDevice.requestAccess(for: .video)`.
3. The app terminates before any permission dialog appears. Apple's page for that method says that calling it without a usage description raises an exception.

This happens on every attempt, so neither the scanner nor the "Scanning needs the camera" message can be reached. The simulator does not show it, because the button is hidden where scanning is unsupported.

Fix: add this to `ReadingList/Info.plist`:
```xml
<key>NSCameraUsageDescription</key>
<string>The camera reads the barcode on the back of a book to fill in its ISBN.</string>
```
[R] 2.1 and 5.1.1(ii): the crash is on the new feature's main path, and the required purpose string is missing.

## Smaller points
- **P3 `ISBNScanner.swift:14-21`:** the sheet has no visible way out in any of its three states, only the swipe down. Wrap the content in a `NavigationStack` with a Cancel button on the leading edge of the toolbar, where Apple's sheet guidelines put it.
- **P3 `ISBNScanner.swift:18`:** the no-access message says "Allow it in Settings" but does not lead there. Add a button that opens `UIApplication.openSettingsURLString`. The text alone does meet the brief.
- **P3 `ISBNScanner.swift:35`:** `try? scanner.startScanning()` drops the error, and the delegate does not implement `dataScanner(_:becameUnavailableWithError:)`. If the camera becomes unavailable after access was granted, the person gets a scanner that does nothing and no explanation. Report both cases back to `ISBNScanner` and show an unavailable message.
- **`older` `AddBookView.swift:53-66`:** `lookUp()` keeps the previous title, author and page count when the new number is unknown or the request fails, and it does not check that a late answer still belongs to the current `isbn`. Someone who scans book A and then an unknown book B can save A's title under B's number. "Look it up" already had this problem, and the scan is one more way in. Fix: compare the requested number with `isbn` after the `await`, and clear fields that the previous lookup filled.

## Held
- **Lock:** the sheet sits above the app's lock screen, but it shows only the camera or a message, and the form behind it stays covered. I found no leak on the paths I traced.
- **Privacy:** the scanned number goes only to the catalogue lookup the privacy policy already describes, and no camera image is stored or sent by this code.
