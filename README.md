# ios-code-review

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Plugin Version](https://img.shields.io/badge/version-0.5.0-blue.svg)](https://github.com/TheMizeGuy/ios-code-review/releases)
[![Claude Code](https://img.shields.io/badge/Claude%20Code-plugin-8A2BE2.svg)](https://claude.com/claude-code)

A [Claude Code](https://claude.com/claude-code) plugin that reviews Swift, SwiftUI and UIKit code on two questions: is it right, and would Apple reject it. A fresh reviewer that has not seen your conversation reads the code and changes nothing.

It is for people who build iOS apps with Claude Code and want a second pair of eyes before they merge or submit. It does not replace your tests, a run on a phone, or App Review itself.

[Install](#install) | [Use](#use) | [How it is tested](#how-it-is-tested) | [Changelog](CHANGELOG.md)

## What a review looks like

[This change](tests/changes/07-newest-backup-first.diff) to a sample app lists the newest backup first. It touches three files, the test included, and looks finished. The report, word for word, with `[...]` where it is cut for this page:

```text
# iOS review: newest backup first, uncommitted change on 880d690

Engineering: **NEEDS WORK** (1)
Submission: **READY** for this change; it adds no rejection risk
[...]

## 1. P0: the nightly clean-up now deletes the newest backup and keeps the oldest 14
`ReadingList/Backups.swift:22`, breaking `ReadingList/Nightly.swift:19`, introduced, read

`Nightly.run` writes tonight's backup, then trims the folder. It isn't in the diff, but it
relies on the old oldest-first order: [...]

1. Someone has backups for days 1 to 14. [...]
2. On night 15 the app writes day 15, so there are 15 files. The loop deletes day 15, the
   one it just wrote.
3. The same happens every night after that. [...]
4. Months later `library.json` can't be read. The app starts empty and says "Go back to a
   backup in Settings". The newest backup there is still day 14, [...]

Fix: in `Nightly.swift:19`, use `dropFirst(backupsKept)`, in the same commit as the new
sort order.
```

[The whole report](tests/runs/2026-12-28/07-newest-backup-first.3.md) also names the test that is missing.

## How it is tested

| December 28, 2026 | Faults stopped | Clean changes stopped |
|---|---|---|
| Twelve changes to a sample app, three runs. The reviewer has the whole app | 24 of 24 | 0 of 12 |
| Twelve real changes to the author's own app, four runs. The reviewer has only the diff | 17 of 32 | 0 of 16 |

The first set is the easy one, written with Claude Code for this purpose, and it is [here to read and repeat](tests/README.md): the app, the changes, the answers, two scripts and every report. One change that was meant to be clean had to be mended and run again, because the reviewer had found a real fault in it.

The second set cannot be published. Of the 15 faults that got through there, the reviewer named 13, at least in part, but graded them as something that can ship. Two it missed.

Both ran on Claude Opus at medium effort, with the text as it is in this repository now: 0.5.0 and the corrections listed as unreleased in the [changelog](CHANGELOG.md). A whole app, team mode and other models have not been measured.

## Install

```bash
claude plugin marketplace add https://github.com/TheMizeGuy/ios-code-review.git
claude plugin install ios-senior-review@ios-code-review
```

Then start a new session, or type `/reload-plugins` in an open one. `claude plugin list` should show `ios-senior-review@ios-code-review`.

**Mind the two names.** You install `ios-senior-review`. What you type in a session starts with `/ios-code-review:`. The first name is the older one, and it stays because existing installs depend on it.

There is nothing to build or configure. The reviewer looks APIs up in the iOS SDK on your Mac, so it wants Xcode installed. To review a pull request it needs [`gh`](https://cli.github.com), signed in.

To update, run `claude plugin marketplace update ios-code-review`, then `claude plugin update ios-senior-review@ios-code-review`.

## Use

| Command | What it reviews |
|---|---|
| `/ios-code-review:review-ios` | Uncommitted work, new files included |
| `/ios-code-review:review-ios staged` | Staged changes |
| `/ios-code-review:review-ios pr` or `pr 123` | This branch's pull request, or that one, against its own base branch |
| `/ios-code-review:review-ios <file or folder>` | That file or folder as it stands |
| `/ios-code-review:review-ios all` | The whole project; use this before an App Store submission |

`--mode engineering` or `--mode submission` asks only one of the two questions. Plain words work too: "review my iOS app", "will Apple reject this?".

`--team`, or the exact phrase "ios team review", sends 4 to 10 reviewers over a whole project and reads the seams between their parts. Nothing else starts it, so you never get ten reviewers you did not ask for.

**How long it takes.** On the small sample app, at medium effort, a review took between 0.3 and 1.3 minutes. On the author's own apps, at Claude Code's highest effort setting, half of 43 reviews took between 17 and 32 minutes. A review runs on your session's model and counts against your Claude usage.

## What comes back

Findings graded P0 (crash, data loss, breach, broken build) to P3 (polish or a test gap), each with the place, what reaches it, what the person then sees and the fix. A finding that Apple may reject the app over also has the guideline number and `[R]` (proven) or `[R?]` (likely, or waiting for a check that reading cannot make).

- Engineering verdict: NEEDS WORK with any P0 or P1, ACCEPTABLE with a P2, else STRONG.
- Submission verdict: WILL BE REJECTED, FIX BEFORE SUBMITTING, LIKELY READY or READY.

The review is static. To let the reviewer build or use a simulator, say in your request that this machine may.

The reviewer reads your project's `CLAUDE.md` and `AGENTS.md`. Where they differ from its check files, they win, so put your house rules and notes for the reviewer there.

## Files

| Path | Holds |
|---|---|
| `ios-senior-review/skills/review-ios/SKILL.md` | The scopes, the brief for the reviewer and what to do with the report |
| `ios-senior-review/agents/senior-ios-reviewer.md` | How to review, grades, verdicts and the report |
| `ios-senior-review/references/dimensions/` | Twelve check files: App Store rejection, privacy, entitlements, security, HIG, accessibility, SwiftUI and UIKit, deep links and extensions, Swift quality, concurrency, performance and memory, platform integration |
| `ios-senior-review/references/team-mode.md` | How to lead several reviewers |
| `ios-senior-review/references/runtime-pass.md` | Builds and simulator, for a machine that may run them |
| `tests/` | The sample app, its twelve changes, the answers and the reports. Not part of the installed plugin |

This is the full text the author uses on his own apps. Only a file with notes about his machine is left out, and the reviewer does without it.

## License

MIT. See [LICENSE](LICENSE).

## Credits

Built by [TheMizeGuy](https://github.com/TheMizeGuy) on the [Claude Code](https://claude.com/claude-code) plugin system. Its sibling [apple-ui-craft](https://github.com/TheMizeGuy/apple-ui-craft-public) asks whether people will love the interface.
