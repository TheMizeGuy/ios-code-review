---
name: review-ios
description: |-
  Senior review of Swift, SwiftUI or UIKit code: is it right, and would Apple reject it. Use for a pull request, a diff, a file, a folder or a whole app, and for requests like "review my iOS app", "check my Swift code", "will Apple reject this?" or "is this ready for the App Store?". Sends one fresh reviewer. Team mode, with 4 to 10 reviewers, starts only on the exact phrase "ios team review" or the `--team` flag; "team review", "full audit" and "thorough review" do not start it.
argument-hint: '[pr [number] | diff | staged | path | all] [--mode engineering | --mode submission] [--team]'
allowed-tools: Bash, Read, Grep, Glob, Edit, Write, Agent
---

# iOS review

Send one `ios-code-review:senior-ios-reviewer` with the brief below, then act on what it finds. It sees the brief and the code, and nothing of this conversation. `${CLAUDE_PLUGIN_ROOT}` is the plugin's folder, the one that holds `skills/`.

## Scope

| Argument | What is reviewed |
|---|---|
| `pr`, `pr <number>` | This branch's pull request, or that number, against its own base branch: `gh pr view [number] --json number,baseRefName,headRefOid`, then `git fetch -q origin <base> pull/<number>/head` and `git diff origin/<base>...<headRefOid>`. A branch without a pull request is compared with `origin/main`, or `origin/master`. |
| none, `diff` | Uncommitted work: `git diff HEAD`, plus new files from `git ls-files --others --exclude-standard` |
| `staged` | `git diff --cached` |
| a file or folder | That |
| `all` | The project without vendored and generated code |

Compare with `origin`, because a local `main` is often far behind. Anything else in the arguments is guidance for the review: put it in the brief.

When the question is whether the app can be submitted, review `all` whatever the argument says, because Apple sees the whole app, and say that you did. When the scope is empty, say so and stop.

When this checkout is not at the commit under review, give the reviewer a detached worktree that is.

## The brief

Leave out what the reviewer reads for itself: the project's rules, targets, plists, entitlements, build settings, dependencies. Give it what the code does not show.

```
Review <pull request, branch or files> at <commit>.
Project: <absolute path of a checkout at that commit>
Change: <the git diff command, base commit included, or "none, judge the files as they stand">
For: <what the change is meant to do, its acceptance criteria and the blast radius it claims>
Proven: <runs on this commit and what they covered: lint, suites, a launch check, screenshots>
Known: <findings already settled, or where they are listed; they come back only with new evidence>
Machine: <no builds, test runs or simulator | what it may run here>
Mode: <both | engineering | submission>
Questions: <what this review must answer>
Report: <absolute path of a file outside the project>
```

Leave out a line that has nothing to say. `Machine` stays "no builds, test runs or simulator" unless the project's rules allow them on this machine and nothing else is building there.

## After the report

Check a P0 or P1 against the code before you act on it. A finding is evidence to weigh, not an order.

- When the review is a step in your own work, such as a pull request gate, go on under the project's review rules: fix what blocks, put the rest in one batch or defer it, and record why.
- When the user asked for the review itself, tell them in plain words what it found, which findings you agree with and what you would do. Change nothing until they answer.

A second review covers only the fix commits: name them in `Change`, and the findings they close in `Known`.

If no report comes back, send the same brief once more. If a safeguard declined it both times, tell the user it was declined, and do not do that review yourself. After any other second failure, review it yourself with `${CLAUDE_PLUGIN_ROOT}/agents/senior-ios-reviewer.md`. A reviewer somebody stopped on purpose has not failed.

## Team mode

On the exact phrase "ios team review" (any case) or `--team`, lead the review yourself with `${CLAUDE_PLUGIN_ROOT}/references/team-mode.md`. Nothing else starts it, so nobody gets up to ten reviewers they did not ask for.
