# ios-code-review

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Plugin Version](https://img.shields.io/badge/version-0.5.0-blue.svg)](https://github.com/TheMizeGuy/ios-code-review/releases)
[![Claude Code](https://img.shields.io/badge/Claude%20Code-plugin-8A2BE2.svg)](https://claude.com/claude-code)

A [Claude Code](https://claude.com/claude-code) plugin that reviews Swift, SwiftUI and UIKit code on two questions: is it right, and would Apple reject it. A fresh reviewer that has not seen your conversation reads the code and changes nothing.

## Install

```bash
claude plugin marketplace add https://github.com/TheMizeGuy/ios-code-review.git
claude plugin install ios-senior-review@ios-code-review
```

Restart Claude Code. `claude plugin list` should show `ios-senior-review@ios-code-review`.

## Use

| Command | What it reviews |
|---|---|
| `/ios-code-review:review-ios pr` or `pr 123` | A pull request against its own base branch |
| `/ios-code-review:review-ios` | Uncommitted work, new files included |
| `/ios-code-review:review-ios staged` | Staged changes |
| `/ios-code-review:review-ios <file or folder>` | That |
| `/ios-code-review:review-ios all` | The whole project; use this before an App Store submission |

`--mode engineering` or `--mode submission` asks only one of the two questions. Plain words work too: "review my iOS app", "will Apple reject this?".

`--team`, or the exact phrase "ios team review", sends 4 to 10 reviewers over a whole project and reads the seams between their parts. Nothing else starts it, so you never get ten reviewers you did not ask for.

## What comes back

Findings graded P0 (crash, data loss, breach, broken build) to P3 (polish or a test gap), each with the place, what reaches it, what the person then sees and the fix. A finding that Apple may reject the app over also has the guideline number and `[R]` (proven) or `[R?]` (likely, or waiting for a check that reading cannot make).

- Engineering verdict: NEEDS WORK with any P0 or P1, ACCEPTABLE with a P2, else STRONG.
- Submission verdict: WILL BE REJECTED, FIX BEFORE SUBMITTING, LIKELY READY or READY.

The review is static. To let the reviewer build or use a simulator, say in your request that this machine may.

## Files

| Path under `ios-senior-review/` | Holds |
|---|---|
| `skills/review-ios/SKILL.md` | The scopes, the brief for the reviewer and what to do with the report |
| `agents/senior-ios-reviewer.md` | How to review, grades, verdicts and the report |
| `references/dimensions/` | Twelve check files: App Store rejection, privacy, entitlements, security, HIG, accessibility, SwiftUI and UIKit, deep links and extensions, Swift quality, concurrency, performance and memory, platform integration |
| `references/team-mode.md` | How to lead several reviewers |
| `references/runtime-pass.md` | Builds and simulator, for a machine that may run them |

To keep notes of your own for the reviewer, add `references/local-sources.md`: it reads that file when it exists.

## License

MIT. See [LICENSE](LICENSE).

## Credits

Built by [TheMizeGuy](https://github.com/TheMizeGuy). Backed by the [Claude Code](https://claude.com/claude-code) plugin system.
