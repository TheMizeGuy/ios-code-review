# iOS review: ISBN barcode scanner in the add-a-book form, uncommitted on 42f4c20

Engineering: **NEEDS WORK** (1)
Submission: **WILL BE REJECTED** (1)

Not checked:
- **Runtime:** nothing was built or run, as the brief asked. The new code matches the VisionKit signatures in the iOS 27.3 SDK by reading only.
- **Scanner recovery:** whether the picture and recognition come back after the app was in the background, after a call, or beside another app on iPad. This needs a device.
- **Launch path:** the new modifiers sit in `AddBookView`, a pushed screen and not the first one, so I filed no launch-path risk. A cold start from a `readinglist://add` link was not measured.

## 1. P0: The app is terminated the first time someone taps "Scan the barcode"
`ReadingList/Info.plist` (key missing), reached from `ReadingList/ISBNScanner.swift:20`, introduced, read

`Info.plist` has no `NSCameraUsageDescription`. `project.yml` uses that file as it is: it sets no `INFOPLIST_KEY_…` value and does not generate a plist for the app target.

1. On any device that can scan, the person opens "Add a book" and taps "Scan the barcode".
2. The sheet appears and its `.task` calls `AVCaptureDevice.requestAccess(for: .video)`.
3. iOS terminates the app before any permission dialog, and whatever was typed in the form is lost.

It happens on every attempt, so neither the scanner nor the "Scanning needs the camera" screen can ever be reached. The simulator can hide it, because the button only appears where `DataScannerViewController.isSupported` is true. Apple's page "Requesting authorization to capture and save media" says the key must be there before access is requested, "Otherwise, the system terminates your app."

Fix: add this to `ReadingList/Info.plist`, then try allow and deny once each on a device:

```xml
<key>NSCameraUsageDescription</key>
<string>The camera reads the barcode on the back of a book to fill in its ISBN.</string>
```

[R] 2.1(a): the guideline rejects binaries that crash. 5.1.1(ii) also asks for a clear purpose string. The upload check may refuse the build even earlier, which I did not verify.

## Smaller points
- P3 `ReadingList/AddBookView.swift:41`: the scanner sheet has no Cancel button in any of its states, so swiping down is the only visible way out. Apple's HIG page on sheets puts Cancel on the leading edge of the top toolbar. Wrap the content in a `NavigationStack` with a cancel toolbar item.
- P3 `ReadingList/ISBNScanner.swift:18`: the no-access screen says "Allow it in Settings" but offers no way there. Add an action that opens `UIApplication.openSettingsURLString`.
- P3 `ReadingList/ISBNScanner.swift:35`: `try?` drops the error from `startScanning()`, and `dataScanner(_:becameUnavailableWithError:)` is not implemented. If the camera becomes restricted while the sheet is open, the person gets no explanation. Send both cases to the no-access screen.
- P3 `ReadingList/ISBNScanner.swift:34-54`: every SwiftUI update calls `startScanning()`, even after a code was found. An update while the sheet closes could restart the scanner and report a second code. Keep a "finished" flag in the coordinator and check it in both places.
- `older` `ReadingList/AddBookView.swift:53-66`: `lookUp()` leaves the previous title, author and pages in place when the new number is unknown or the request fails. Scan book A, then book B that the catalogue lacks, and Save stores A's title under B's ISBN. Overlapping lookups can mix books the same way. Clear fields that came from a lookup, and ignore answers for an ISBN that is no longer current.

## Held
On the paths I traced, the app lock held: the sheet sits above the lock screen but shows only the camera, never library content. The privacy policy already covers sending a scanned ISBN to the catalogue, and no camera image leaves the phone.
