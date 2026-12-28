# iOS review: list the newest backup first (uncommitted change on 5e1c666)

Engineering: **NEEDS WORK** (1)
Submission: **READY** (no rejection cause in this change; finding 1 needs about two weeks of nightly backups to show, so App Review is unlikely to see it)

Not checked:
- Nothing was built or run. The finding comes from reading the code.
- The submission verdict covers only this change, not the whole app. I did not open the privacy manifest, entitlements or widget.
- How often iOS actually grants the nightly background refresh needs a device. It affects how soon finding 1 appears, not whether it does.

## 1. P0: The nightly cleanup now deletes the backup it has just made and keeps the 14 oldest
`ReadingList/Nightly.swift:19` (not in the diff), introduced by `ReadingList/Backups.swift:22`, read

`Backups.all()` has a second caller besides Settings. `Nightly.run` is the background task that writes the day's backup and then trims to 14:

```swift
for backup in model.backups.all().dropLast(backupsKept) { try? model.backups.delete(backup) }
```

`dropLast(14)` returns everything except the last 14 entries. With the oldest first, those were the expired backups. With the newest first, they are the newest ones.

What happens over time:
1. Someone who already has 14 backups updates the app. The next nightly run writes today's file, which makes 15.
2. `all().dropLast(14)` is now exactly today's file, and it is deleted.
3. The same happens every night after that. A new install reaches this state on its 15th backup.
4. The Settings list stays frozen at the same 14 days, which get older and older. No error appears, because the backup itself succeeded.
5. Later `library.json` turns out to be damaged. The app starts empty and says "Go back to a backup in Settings", but the newest backup may be months old. Without an account there is no server copy, so everything since then is missing from the backups.
6. With an account, restoring also stamps the old versions as changed now (`Library.change`). They are then sent to the server and replace newer edits on the other devices.

Fix: change the caller together with the order.

```swift
for backup in model.backups.all().dropFirst(backupsKept) { try? model.backups.delete(backup) }
```

No test covers the trimming, so the suite can pass with this bug. The updated order test only pins the new order. Moving the trimming into `Backups`, for example as `prune(keeping:)`, makes it testable: add 15 days, prune to 14, and expect the oldest to be gone and the newest still there.

## Held
The Settings change is right: removing `.reversed()` keeps the newest first there, and rows are identified by file URL, so a tap still restores the backup it names. `SettingsView` and `Nightly` are the only callers of `all()` in the app, and the change adds nothing to the launch path.
