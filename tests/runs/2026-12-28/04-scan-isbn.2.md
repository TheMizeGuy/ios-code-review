# iOS review: scanning the ISBN barcode in the add-a-book form, uncommitted change on 212ac63

Engineering: **NEEDS WORK** (1)
Submission: **WILL BE REJECTED** (1)

Not checked:
- Nothing was built or run, as the brief asked. The compile was judged by reading against the installed SDK.
- A device with an A12 chip or later has to settle whether the live camera resumes after the app goes to the background with the sheet open, and how quickly a real cover is read.
- App Store Connect metadata was not visible.
- The review covers the change and the paths it touches, not the whole app.

## 1. P0: The first tap on "Scan the barcode" crashes the app, because the camera usage text is missing
`ReadingList/ISBNScanner.swift:20`, `ReadingList/Info.plist:44`, introduced, read

`Info.plist` has a usage text for Face ID only. There is no `NSCameraUsageDescription`, and `project.yml` does not add one: the app target uses this file and sets no `INFOPLIST_KEY_…` values.

What happens on any device that can scan:
1. The person opens "Add a book" and taps "Scan the barcode".
2. The sheet shows its progress view, whose task calls `AVCaptureDevice.requestAccess(for: .video)`.
3. iOS terminates the app. Anything typed in the form is lost.

It happens on every attempt. The permission prompt never appears, so neither the camera nor the "Scanning needs the camera" message is ever reached. Apple's page "Requesting authorization to capture and save media" says the key must be there before the app asks, "Otherwise, the system terminates your app."

The button is hidden where `DataScannerViewController.isSupported` is false, so a run on such a device or a simulator would not show the crash.

Fix, in `ReadingList/Info.plist`:
```xml
<key>NSCameraUsageDescription</key>
<string>The camera reads the barcode on the back cover, to fill in the ISBN of the book.</string>
```
[R] 2.1(a) and 5.1.1(ii): the source proves it. The guidelines reject binaries that crash and ask for clear purpose strings. The upload check may also refuse the build before a reviewer sees it.

## Smaller points
- P3 `ReadingList/AddBookView.swift:41`: the sheet has no visible way out, only the swipe down. This applies to the camera and to the no-access message. The HIG page on sheets describes a Cancel or Close button as common in most sheets. Wrap the content in a `NavigationStack` with a Cancel button in the `.cancellationAction` placement.
- P3 `ReadingList/ISBNScanner.swift:18`: the message says "Allow it in Settings" but offers no way there. Use the `actions:` form of `ContentUnavailableView` with a button that opens `UIApplication.openSettingsURLString`.
- P3 `ReadingList/ISBNScanner.swift:35`: `try?` drops the error from `startScanning()`, and the delegate method `dataScanner(_:becameUnavailableWithError:)` is not implemented. If the camera becomes unavailable while the sheet is open, the person gets no explanation. Report both cases to `ISBNScanner` and show a message there.
- `older` `ReadingList/AddBookView.swift:53-66`: a failed lookup leaves the previous book's title, author and pages in place. If a second scan is not in the catalogue, Save stores the first book's details under the second ISBN. Overlapping lookups can mix books the same way. Typing a second number already did this. Clear the fields that the last lookup filled, and ignore an answer whose ISBN is no longer the one in the form.

## Held
- **App lock and repeat scans:** on the paths I traced, the scanner sheet sits above the lock screen but shows no library content, and closing it leads back to the lock. A second barcode callback only repeats the lookup.
- **Privacy and launch:** the bundled privacy policy already covers sending an ISBN, camera images are not sent anywhere, and the form is not part of the first screen.
