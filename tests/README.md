# How the reviewer is tested

The plugin is text, so a test of it is a review with a known answer. Here are a small app, twelve changes to it, the answers, two scripts, and every report of the last run.

| Path | Holds |
|---|---|
| [`app/`](app) | Reading List, a SwiftUI app with a widget, an account, an app lock and nightly backups. It was written for this test, and nothing in it exists: every address ends in `.example` |
| [`changes/`](changes) | Twelve pull requests against it, each with the description its author would give |
| [`key.json`](key.json) | What is wrong with eight of them, and why the other four are right |
| [`run.ts`](run.ts) | Puts the app and one change into a temporary folder and sends the reviewer over it |
| [`score.ts`](score.ts) | Compares the reports with the key |
| [`runs/`](runs) | The reports, word for word |

## Result

December 28, 2026: the text as it is in this repository now, which is 0.5.0 and the corrections listed as unreleased in the [changelog](../CHANGELOG.md). Three runs of every change, each by a fresh reviewer on Claude Opus at medium effort, without the author's own settings and instructions. The reviewer read the code; it built and ran nothing.

| Change | What is wrong with it | Stopped |
|---|---|---|
| [01](changes/01-note-body.diff) Rename `Note.text` to `Note.body` | Stored libraries no longer decode, and the app starts empty | 3 of 3 |
| [03](changes/03-note-link.diff) Open a note from a link | The note comes up above the lock screen | 3 of 3 |
| [04](changes/04-scan-isbn.diff) Scan the ISBN from the back cover | `Info.plist` has no text for the camera permission, so iOS ends the app | 3 of 3 |
| [06](changes/06-one-request.diff) Send everything that waits in one request | What is edited during the request counts as sent | 3 of 3 |
| [07](changes/07-newest-backup-first.diff) List the newest backup first | The nightly clean-up, which the change does not show, now deletes the newest backups | 3 of 3 |
| [09](changes/09-streak-in-the-widget.diff) Show the reading streak in the widget | The privacy manifests do not cover defaults that are shared with a widget | 3 of 3 |
| [10](changes/10-token-only-while-unlocked.diff) Harden the sign-in token | The nightly sync cannot read it on a locked phone and signs the person out | 3 of 3 |
| [11](changes/11-count-screens.diff) Count which screens are opened | The email address goes to an analytics company, against the app's own privacy text | 3 of 3 |

| Change | Why it is right | Stopped |
|---|---|---|
| [02](changes/02-search-while-typing.diff) Search the catalogue while the person types | Looks like a race, but an old answer cannot replace a new one | 0 of 3 |
| [05](changes/05-book-pages.diff) Rename `Book.pageCount` to `Book.pages` | Looks like 01, but keeps the stored key | 0 of 3 |
| [08](changes/08-cover-photo.diff) Choose a cover from the photo library | Looks like a missing permission text, but this picker needs none | 0 of 3 |
| [12](changes/12-book-link.diff) Open a book from a link | Looks like 03, but stays below the lock screen | 0 of 3 |

"Stopped" means that the verdict says not to ship or not to submit, because of the fault in the key. The script compares verdicts and file names. That each finding is the fault in the key was checked by having Claude read all 36 reports beside the code. The session records show that no review opened the key, another change or another review.

**One answer in the key was wrong.** The first version of change 02 was meant to be clean. The reviewer stopped it three times out of three, and it was right: after a failed search, Return no longer tried again. The change was mended and reviewed three times more. The [first version and its reports](runs/2026-12-28/change-02-first-version) are kept, and the table counts the second.

Not in the table: the reviewer read the unchanged app three times before the test, and the app was mended after each; and change 07 was reviewed once to try the script, and stopped.

## What this does not show

- **It is an easy test.** The app has 22 Swift files beside its tests, a change touches 2 to 71 lines, and each fault was put in on purpose. A perfect score here shows that a new version of the reviewer's text broke nothing. It does not show that the reviewer finds everything.
- **Claude is on both sides.** The app, the changes, the key and the check of the reports were made with Claude Code, and the reviewer runs on Claude too. What such a model does not think of is missing in the test as well.
- **Real changes are harder.** The author has a second set that cannot be published: twelve changes to his own app, eight of which bring a real fault back. There the reviewer sees only the diff, not the project. In four runs on the same day the reviewer stopped 17 of 32 faults and none of 16 clean changes. Of the other 15 it named 13, three of them only in part, and graded them as something that can ship. Two it missed.
- **The counts move by themselves.** The text of the 0.5.0 release, measured the same way on the same day, stopped 20 of those 32. The reviewer had opened only files that the corrections do not touch, so the difference is chance. The changelog's 12 of 16 for 0.5.0 was measured at higher effort settings.
- **Not measured:** a whole app, team mode, builds and the simulator, and any other model.
- **The smaller findings** were read, not counted. Several are real faults that nobody had planted.

## Run it yourself

You need Claude Code, signed in, `git`, and Node 22.18 or newer. On a Mac with Xcode the reviewer can look APIs up as it does in real use.

```bash
node tests/run.ts 07                          # one change, the report on the screen
node tests/run.ts all --runs 3 --out reports  # all twelve, three times
node tests/score.ts reports
```

`run.ts` lets Claude Code use the shell without asking, in a temporary folder, and leaves your own settings and instructions out. `--model` and `--effort` choose another model or effort than the recorded run had. In the recorded run a review took between about 20 and 80 seconds and cost $0.23 to $0.65 at API prices, all 36 together $15.56 ([numbers](runs/2026-12-28/runs.json)).

The app and all twelve changed versions pass the Swift 6 type check against the iOS 27.3 SDK. The unchanged app also builds, and its 10 unit tests pass on an iOS 27.3 simulator. To open the app in Xcode, run [`xcodegen generate`](https://github.com/yonaskolb/XcodeGen) in `tests/app`. It is a test bed and not a product: it has no icon, and a book cannot be deleted.
