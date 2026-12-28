# iOS review: newest backup first, uncommitted change on 880d690

Engineering: **NEEDS WORK** (1)
Submission: **READY** for this change; it adds no rejection risk
Not checked: nothing was built or run, as the brief asks. Finding 1 comes from reading the code. I did not audit the rest of the app for submission.

## 1. P0: the nightly clean-up now deletes the newest backup and keeps the oldest 14
`ReadingList/Backups.swift:22`, breaking `ReadingList/Nightly.swift:19`, introduced, read

`Nightly.run` writes tonight's backup, then trims the folder. It isn't in the diff, but it relies on the old oldest-first order:

```swift
for backup in model.backups.all().dropLast(backupsKept) { try? model.backups.delete(backup) }   // backupsKept = 14
```

With newest first, `dropLast(14)` returns the newest entries beyond 14, and those are deleted.

1. Someone has backups for days 1 to 14. An existing user who already has 14 is in this state right after updating.
2. On night 15 the app writes day 15, so there are 15 files. The loop deletes day 15, the one it just wrote.
3. The same happens every night after that. The folder stays at days 1 to 14, and `try?` and the background task mean nothing reports it.
4. Months later `library.json` can't be read. The app starts empty and says "Go back to a backup in Settings". The newest backup there is still day 14, so without an account to sync from, every later book and note is gone.

Fix: in `Nightly.swift:19`, use `dropFirst(backupsKept)`, in the same commit as the new sort order.

## Smaller points
- P3 `ReadingListTests/BackupsTests.swift:8`: the changed expectation is right for the new order, but no test covers the clean-up, so the suite can pass with finding 1 in it. Move the trimming into `Backups`, for example `prune(keeping:)`, and call it from `Nightly`. Then test that 15 days trimmed to 14 lose only the oldest.

## Held
The order in Settings held on the paths I traced: the list was already newest first through `.reversed()`, so people see no difference there. Restore uses the tapped backup itself, not its position, and `all()` has no other callers in the app.
