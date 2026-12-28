I've finished reading the change, its callers, the tests and Apple's documentation. Here is the report.

# iOS review: reading streak in the widget, uncommitted on e6f7e03

Engineering: **ACCEPTABLE** (1, 2)
Submission: **WILL BE REJECTED** (1)

Not checked:
- **Build and tests:** nothing was built or run, as the brief asked.
- **Widget layout:** whether the small widget fits a three-line title, the streak and the progress bar at large text sizes needs a device or simulator.
- **Update timing:** I could not confirm when WidgetKit reloads a widget after an app update. Finding 2 assumes that any such reload can come before the app is first opened.
- **Version number:** both Info.plists still say 1.4 (31). If that build is already uploaded, raise the number before the next upload.

## 1. P2: The widget now uses `UserDefaults` but has no privacy manifest, and the app's manifest gives the wrong reason
`ReadingListWidget/ReadingWidget.swift:34`, `Shared/Streak.swift:9`, `ReadingList/PrivacyInfo.xcprivacy`, introduced, read

Until now the widget only read a JSON file. `Streak.shared.days()` makes it read `UserDefaults`, which is a required-reason API. `project.yml` gives the widget only the sources in `ReadingListWidget` and `Shared`, and neither folder contains a `PrivacyInfo.xcprivacy`.

Apple's page "Describing use of required reason API" says the bundle that includes each executable needs its own manifest reporting the API. It also says App Store Connect does not accept apps that leave this out.

The app's own manifest lists only `CA92.1`, which Apple limits to information "only accessible to the app itself". The streak is now shared through the app group, and that needs `1C8F.1`.

Fix:
- Add `ReadingListWidget/PrivacyInfo.xcprivacy` with `NSPrivacyTracking` false, an empty list of collected data types, and `NSPrivacyAccessedAPICategoryUserDefaults` with reason `1C8F.1`.
- In the app's manifest, add `1C8F.1` next to `CA92.1`. Keep `CA92.1`, because the email and lock settings still use the app's own defaults.

[R] 5.1.1 / upload check: the missing widget manifest is proven by the source. The wrong reason in the app's manifest is [R?], because the upload check may not catch it.

## 2. P2: After the update, an existing streak can be missing from the widget
`ReadingList/ReadingListApp.swift:32`, `Shared/Streak.swift:12-19`, introduced, read

1. Someone who is not signed in has a 12-day streak and installs the update.
2. The widget draws before the app has been opened. The app group has no streak yet, so the widget shows none.
3. They open the app. `moveToGroup()` moves the streak and the library shows "12 days in a row", but nothing reloads the widget.
4. The widget stays without the streak until they change a book or the reload due around 2:00 the next morning.

The only reload call is in `Library.showInWidget()`, which runs on a book save, a restore or a sync merge. Signed-in people get it from the sync at launch, unless that sync fails.

Fix: have `moveToGroup()` return whether it moved anything, and reload in `AppModel.init`:
```swift
if Streak.moveToGroup() { WidgetCenter.shared.reloadAllTimelines() }
```

## Smaller points
- P3 `ReadingListWidget/ReadingWidget.swift:30-31`: a broken streak stays visible until at least 2:00, and longer if the system delays the reload, because `.after` gives no exact time. Add a second entry dated at the next midnight with `Streak.shared.days(on: midnight)`, and keep the reload policy.
- P3 `ReadingListWidget/ReadingWidget.swift:42-47`: the streak is drawn only when a book is open. Finishing the only open book extends the streak but removes it from the widget. Move the label out of the `if let` if that is not intended.
- P3 `ReadingListWidget/ReadingWidget.swift:46`: VoiceOver gets only "12 days", without saying what they count. Add `.accessibilityLabel("\(entry.streak) days in a row")`.
- P3 `ReadingList/SettingsView.swift:19`: the note under the Face ID lock says the widget shows the book title in any case. It now shows the streak too, so add that.
- P3 `Shared/Streak.swift:12`: no test covers the move, and its fixed stores make it hard to test. Pass in both `UserDefaults`, then test that day and count arrive, that the old keys go, and that a second call changes nothing.

## Held
Held on the paths I traced: the move is safe to repeat, every streak reader and writer uses the group store, and the streak is written before the widget reloads. The 26-hour offset lands after midnight on clock-change days too, and the change adds no view structure to the launch path.
