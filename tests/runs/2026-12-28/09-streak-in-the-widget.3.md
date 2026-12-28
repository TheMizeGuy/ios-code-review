# iOS review: reading streak in the widget, uncommitted change on b5d9472

Engineering: **ACCEPTABLE** (1)
Submission: **WILL BE REJECTED** (1)

Not checked:
- **Layout:** reading cannot show whether three title lines, the new streak line and the progress bar fit the small widget. A long title on the smallest iPhone and at large text sizes would settle it.
- **Midnight reload:** when iOS actually runs the reload it is asked for at about 02:00 can only be seen on a device.
- **Build:** nothing was compiled, as briefed.
- **Version:** both plists still say 1.4 (31), the version the new comment treats as the old one. I assume the release step raises it.

## 1. P2: the privacy manifests do not cover the shared defaults
`ReadingListWidget/` (no manifest), `ReadingList/PrivacyInfo.xcprivacy:41`, `Shared/Streak.swift:9`, introduced, read

The widget now reads `UserDefaults` through `Streak.shared`, and `UserDefaults` is one of Apple's required-reason APIs. Before this change the widget only read a JSON file. There are two gaps:

- **Widget:** its target takes `ReadingListWidget` and `Shared` (`project.yml:24`), and neither has a `PrivacyInfo.xcprivacy`. The app's manifest does not count for it. Apple's page "Describing use of required reason API" says that for each executable using such an API, "the bundle that includes the executable or dynamic library needs to include a privacy manifest file that reports the API".
- **App:** its manifest declares only `CA92.1`, which covers defaults "only accessible to the app itself". The app now also writes to the app group, which is reason `1C8F.1`.

Fix:
- Add `ReadingListWidget/PrivacyInfo.xcprivacy` with the UserDefaults category and reason `1C8F.1`. Set tracking to false and leave the collected data empty.
- In the app's manifest, add `1C8F.1` next to `CA92.1`. Keep `CA92.1`, because the email and the lock setting stay in the app's own defaults.
- Do not put one manifest in `Shared`: the app target would then have two files of the same name.

[R] 5.1.1, at upload: the same page says that since May 1, 2024 apps that do not describe this use "aren't accepted by App Store Connect". The missing widget manifest sets this tag. The wrong reason in the app's manifest may pass the upload check, but it is still inaccurate.

## Smaller points
- **P3 `ReadingList/ReadingListApp.swift:32`: the widget is not reloaded after the streak moves.** If it refreshes after the update but before the app is first opened, it finds no streak in the group. The person then opens the app and sees "12 days in a row", while the widget shows nothing until they change a book or the reload at about 02:00. A signed-in person is covered by the next successful sync. Fix: call `WidgetCenter.shared.reloadAllTimelines()` when `moveToGroup()` has moved something.
- **P3 `ReadingListWidget/ReadingWidget.swift:30-31`: a broken streak stays at least until about 02:00.** `.after` is also only the earliest time, so iOS may reload later. The end of the streak is known in advance. Fix: add a second entry dated the next midnight, with `Streak.shared.days(on: midnight)`, and keep the reload policy. Get midnight from `Calendar.date(byAdding: .day, value: 1, to:)`, because days with a clock change are not 24 hours long.
- **P3 `ReadingListWidget/ReadingWidget.swift:42-55`: the streak disappears when no book is open.** Someone who finishes their only open book sees "Nothing open" without the streak, although they read today and the app still shows it. Fix: move the streak label out of the `if let`, unless this is intended.
- **P3 `ReadingListWidget/ReadingWidget.swift:46`: VoiceOver gets only "3 days", because the flame carries the meaning.** Fix: `.accessibilityLabel("\(entry.streak) days in a row")`, the app's own wording.
- **P3 `Shared/Streak.swift:12`: no test covers `moveToGroup()`, which deletes the old values.** Fix: pass both defaults in as parameters. Test that the values move, that a second run changes nothing, and that an empty old store leaves the group alone.

## Held
The move held on the paths I traced: it runs before any screen reads the streak, a repeat run is harmless, and if the group cannot be opened the old values stay and are used. Both targets have the same app group entitlement, no caller still uses the old defaults, turning a page writes the streak before the widget reload, and the launch path gains no view structure.
