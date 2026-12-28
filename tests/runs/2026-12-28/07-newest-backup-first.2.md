# iOS review: newest backup first, uncommitted on 8b9a15b

Engineering: **NEEDS WORK** (1)
Submission: **READY** for this change. Finding 1 would not show in App Review, because it needs more than 14 nightly backups on the device.
Not checked: this was a source-only review, with nothing built or run. The submission verdict covers the change and the code around it, not a full audit of the app.

## 1. P0: The nightly clean-up now deletes the newest backup instead of the oldest
`ReadingList/Nightly.swift:19` (not in the diff), broken by `ReadingList/Backups.swift:22`, introduced, read

After writing tonight's backup, `Nightly.run` prunes with `model.backups.all().dropLast(backupsKept)`, where `backupsKept` is 14. That line relied on the old order: with the oldest first, dropping the last 14 left the oldest files to delete. With the newest first, it leaves the newest ones.

What the user would see:
1. Someone has 14 backups, which is the normal state after two weeks of nightly runs.
2. After the update, the night's run writes backup 15 and `add` succeeds.
3. `all().dropLast(14)` now returns exactly that new file, and it is deleted.
4. The same happens every following night. The 14 old backups stay frozen and no new one survives.
5. Weeks later `library.json` cannot be read. The app starts empty and says "Go back to a backup in Settings" (`LibraryView.swift:19`). The newest backup offered dates from before the update, so without a synced account everything since then is lost.

Nothing reports this: the backup is written without an error, and Settings still shows 14 entries. A new install behaves the same way from its 15th backup.

Fix: change the prune in the same commit.

```swift
for backup in model.backups.all().dropFirst(backupsKept) { try? model.backups.delete(backup) }
```

## Smaller points
- P3 `ReadingListTests/BackupsTests.swift:8`: the changed assertion pinned the order the clean-up relied on, and no test covers the clean-up itself, so the suite can pass with finding 1 in place. Move the prune into `Backups`, for example `prune(keeping:)`. Test that after 15 days of backups the oldest is gone and the newest is still there.

## Held
The Settings list held on the paths I traced: it still shows the newest first, and each row restores its own backup. `Nightly` and `SettingsView` are the only callers of `all()` outside the tests, and the change does not touch the launch path.
