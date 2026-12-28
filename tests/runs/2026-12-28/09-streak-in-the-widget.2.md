# iOS review: reading streak in the widget, uncommitted change on 971e3aa

Engineering: **ACCEPTABLE** (1, 2)
Submission: **WILL BE REJECTED** (1)

Not checked:
- **Small widget layout:** a three-line title, the streak line and the progress bar now share a small widget. The title may be cut shorter on small phones or at large text sizes. Previews on the smallest phone, including a large text size, would settle it.
- **Reload timing:** I could not tell when WidgetKit really runs the 02:00 reload, or whether the system reloads the widget by itself after an app update. A device would settle both.
- **Not run:** no build, tests or lint, as the brief asked.
- **Not read:** the add-book and catalogue screens, the API and keychain code, and the library, backup and router tests. A search of all Swift files found no streak or defaults use in them.

## 1. P2: The privacy manifests do not cover the shared defaults
`ReadingList/PrivacyInfo.xcprivacy:41`, `project.yml:32` (widget target), introduced, read

There are two gaps:
- **The widget has no privacy manifest.** `Streak.shared.days()` makes it use `UserDefaults` for the first time. The only `.xcprivacy` file in the project is in the app's folder, and the widget is built from `ReadingListWidget` and `Shared`.
- **The app declares only `CA92.1`.** Apple says this reason does not permit "writing information that can be accessed by other apps". Defaults shared within an app group have their own reason, `1C8F.1`.

Apple's page "Describing use of required reason API" says the bundle containing each executable that uses such an API needs a manifest reporting it. It also says App Store Connect does not accept apps that leave the use undescribed.

Fix:
- Add `ReadingListWidget/PrivacyInfo.xcprivacy` with the UserDefaults category and `1C8F.1`.
- Add `1C8F.1` beside `CA92.1` in the app's manifest. Keep `CA92.1`, because the email and lock settings still use the app's own defaults.

[R] 5.1.1, upload check: the missing widget manifest is proven by source. The app's incomplete reason is [R?], since the upload check may not catch it; App Store Connect would settle that.

## 2. P2: After the update, an existing streak can be missing from the widget
`ReadingList/ReadingListApp.swift:32`, `Shared/Streak.swift:12-20`, introduced, read

1. Someone with a five-day streak who is not signed in updates the app. If the widget reloads before the app is opened, it finds no streak in the group and shows none.
2. They open the app. `moveToGroup()` copies the streak, but nothing reloads the widget. Without an account, `Sync.runOnce()` returns before `library.merge`, which is what would reload it.
3. The app says "5 days in a row" and the widget shows nothing. That lasts until they save a book change, or until the next scheduled reload at 02:00 or later.

Fix: call `WidgetCenter.shared.reloadAllTimelines()` after a successful move. For example, let `moveToGroup()` return whether it moved anything, and reload from `AppModel.init`.

## Smaller points
- P3 `ReadingListWidget/ReadingWidget.swift:30-31`: a broken streak stays visible from midnight until at least 02:00, because `.after` only gives the earliest reload time. Add a second entry dated at the next start of day, with `Streak.shared.days(on: thatDate)`, so the change needs no reload. Get that date with `Calendar.date(byAdding: .day, value: 1, to: startOfToday)`, and keep the later reload.
- P3 `ReadingListWidget/ReadingWidget.swift:42-55`: the streak is drawn only while a book is open. Finishing the only open book switches the widget to "Nothing open" and hides a live streak that the app still shows. Show the streak in both branches.
- P3 `ReadingListWidget/ReadingWidget.swift:46`: the visible text is only "5 days", so VoiceOver does not say what is counted. Add `.accessibilityLabel("\(entry.streak) days in a row")`.
- P3 `Shared/Streak.swift:12`: the one-time move has no test, and its hard-coded stores make one awkward. Pass the old and new defaults as parameters. Then test that both values arrive, the old keys go, and a second call changes nothing.

## Held
These held on the paths I traced: both targets have the same app group entitlement, the move runs before any streak is read or written, and a second launch cannot overwrite a newer streak. Reading a page stores the streak before the widget reload, and no caller still uses the old store.
