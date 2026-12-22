# ios-code-review

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Plugin Version](https://img.shields.io/badge/version-0.4.0-blue.svg)](https://github.com/TheMizeGuy/ios-code-review/releases)
[![Claude Code](https://img.shields.io/badge/Claude%20Code-plugin-8A2BE2.svg)](https://claude.com/claude-code)
[![Model](https://img.shields.io/badge/model-session--model-orange.svg)](https://www.anthropic.com/claude)
[![Platform](https://img.shields.io/badge/platform-iOS%20%7C%20iPadOS%20%7C%20watchOS%20%7C%20tvOS%20%7C%20visionOS-lightgrey.svg)](https://developer.apple.com)

A [Claude Code](https://claude.com/claude-code) plugin that dispatches a senior iOS developer agent — on the model your session chooses, with no model pin — to review your Swift / SwiftUI / UIKit code. The agent simulates **both** the Apple App Review team **and** a senior Apple platform engineer, producing two independent verdicts — and verifies runtime behavior on a real simulator via [XcodeBuildMCP](https://xcodebuildmcp.com) when available.

Two dispatch modes:

- **Standard** (default) — single `senior-ios-reviewer` agent. Typically 15-25 min. Best for diffs, features, or codebases under ~80 Swift files.
- **Team** (requires the exact phrase "ios team review" or `--team`) — the orchestrator acts as team lead per the `ios-team-lead` manual: maps the codebase, partitions it into 4-10 non-overlapping scopes, dispatches `senior-ios-reviewer` sub-agents in one parallel wave, adds a dedicated runtime-verification agent and a mandatory seam review at the partition boundaries, and consolidates findings into one unified report with single submission + engineering verdicts. Typically 45 min or more (a parallel wave of reviewers, each about as long as a standard review, then the runtime pass and consolidation). Best for whole-project audits, multi-target apps, and pre-submission reviews (30+ Swift files; 100+ is the sweet spot).

The reviewer is a fresh-context subagent with strict **read-only** tool access. Findings come back with a rejection-risk tag, a P0-P3 defect grade, their evidence class, the guideline number for App Review findings, and a concrete Swift rewrite. A finding that rests on an Apple rule or API contract names the source behind it. The orchestrator presents the report and asks which findings to apply — nothing is auto-fixed without your explicit selection.

> **Note — this repo previously shipped a standalone skill (`SKILL.md`).** That skill was replaced on 2026-04-14 with a proper plugin containing an orchestrator skill and a dedicated subagent. The plugin is a strict upgrade: fresh-context reviewer, no model pin, read-only tool access. Old `SKILL.md` consumers should switch to the plugin via the install instructions below.

## What it does

When you invoke the `review-ios` skill (or ask Claude to review your iOS app), the plugin:

1. **Scope resolution** — single file, directory, git diff (including untracked new files), staged, PR diff, or whole project. For App Store submission reviews, `diff` auto-expands to `all` (Apple sees the whole app, not your diff).
2. **Apple-specific context gathering** — `Info.plist`, `*.entitlements`, `PrivacyInfo.xcprivacy`, build settings (deployment target, Swift version/language mode), shared-scheme diagnostics (TSan/ASan), targets enumerated by `productType` (App Clip, NSE, widgets, watchOS), third-party deps, linter config, simulator availability.
3. **Agent dispatch** — fresh-context subagent (session model, no pin) with read-only tools, running in two simultaneous modes:
   - **App Review Simulation** — Apple App Review team persona, checks all 5 guideline categories, top rejection causes with real-world frequencies
   - **Senior Engineering Review** — senior Apple platform engineer, checks Swift quality, Swift 6 concurrency, performance, HIG conformance, accessibility, platform integration
4. **The agent** reads code, runs `swiftlint`/`periphery`/`xcodebuild analyze` if available, drives a simulator pass (build, UI tests, screenshots at default + `.accessibility3` Dynamic Type) when one is available, and returns evidence-tagged findings in its final message (an oversized report goes to a file it names, outside your project). In team mode the team lead runs the build-backed tools (`xcodebuild analyze`, `periphery`) once before the wave, each reviewer runs only `swiftlint lint` on its own files, and only the runtime-verification agent drives the simulator
5. **Present results** — the orchestrator displays the verbatim report with **both** summary tables and **both** verdicts, then asks which findings you want applied

## Installation

```bash
# 1. Add this repo as a marketplace
claude plugin marketplace add https://github.com/TheMizeGuy/ios-code-review.git

# 2. Install the plugin
claude plugin install ios-senior-review@ios-code-review

# 3. Restart Claude Code for the plugin to load
```

After restart, verify with `claude plugin list` and look for `ios-senior-review@ios-code-review`.

## Usage

| Invocation | What it reviews |
|---|---|
| `/ios-code-review:review-ios` | Uncommitted + staged + new (untracked) Swift changes (default), both review modes |
| `/ios-code-review:review-ios all` | Whole project, both modes (recommended for pre-submission) |
| `/ios-code-review:review-ios all --mode submission` | Whole project, App Review Simulation only |
| `/ios-code-review:review-ios all --mode engineering` | Whole project, Senior Engineering Review only |
| `/ios-code-review:review-ios staged` | Only staged changes |
| `/ios-code-review:review-ios pr` | Diff vs the default branch (main/master, origin before local; stops and asks if none exists) |
| `/ios-code-review:review-ios MyApp/Auth/` | All Swift files in `MyApp/Auth/` |
| `/ios-code-review:review-ios MyApp/Auth/LoginView.swift` | Single file |

### Team mode (explicit opt-in required)

| Invocation | What it does |
|---|---|
| `/ios-code-review:review-ios all --team` | Team review of the whole project (team lead picks 4-10 agents) |
| `/ios-code-review:review-ios all --team --mode submission` | Team review, submission mode only |
| `/ios-code-review:review-ios all --team --mode engineering` | Team review, engineering mode only |

Natural-language trigger: the exact phrase **"ios team review"** (case-insensitive). Examples:
- "do an ios team review"
- "ios team review before I submit"
- "run an iOS team review on this project"

Generic phrases like "team review", "full audit", "thorough review", or "do a team review of my iOS app" do NOT activate team mode — they default to standard. This avoids accidentally dispatching a long-running multi-agent review when the user wanted a thorough single-agent one.

You can also ask Claude in plain English: "review my iOS app", "will Apple reject this?", "audit my Swift code", "TestFlight rejected my build, what's wrong?". The skill description triggers automatically.

## Walkthrough

A concrete run of the default flow, from install to applied fix:

1. **Install** — follow [Installation](#installation) above, then restart Claude Code.
2. **Invoke** — inside a Swift project, run `/ios-code-review:review-ios all` (or just ask "review my iOS app before I submit").
3. **What happens** — the skill resolves scope to the whole project, gathers `Info.plist`/entitlements/privacy-manifest/build-settings context in parallel, then dispatches the `senior-ios-reviewer` agent with that context baked into a self-contained prompt. The agent reads every file in scope, reads the `references/dimensions/` check tables for the dimensions in play, runs `swiftlint`/`periphery`/`xcodebuild analyze` if installed, drives a simulator pass if one is available, and returns its full report.
4. **Output shape** — the orchestrator displays the report verbatim: a header (scope, modes run, tooling results, dimension files read, finding counts), a Submission Readiness table and an Engineering Quality table, the numbered findings themselves (tag, grade, evidence class, file:line, current code, suggested fix), at most two lines on what was checked and held, both verdicts, and recommended next steps.
5. **Apply findings** — the orchestrator then asks which findings to apply (e.g., "all [R] and [R?]", "all P0 and P1", "finding 3 and 7", or "skip"). Nothing is changed until you say so.
6. **Verify** — after applying fixes, ask it to re-run the review on the same scope, or run `swiftlint`/`xcodebuild build` yourself to confirm nothing regressed.

Team mode follows the same install → invoke → output → apply → verify shape; the difference is Step 3 (map → partition → show the plan → run the build-backed tooling once → dispatch a wave of reviewers → runtime pass → seam review → consolidate) and a richer Step 4 output (partition table, per-agent attribution, seam findings, pattern findings).

## Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `claude plugin list` doesn't show `ios-senior-review@ios-code-review` | Restart step skipped, or the marketplace add failed silently | Re-run `claude plugin marketplace add https://github.com/TheMizeGuy/ios-code-review.git`, then `claude plugin install ios-senior-review@ios-code-review`, then fully restart Claude Code |
| Skill doesn't trigger from plain English | Phrasing didn't match a trigger and no explicit invocation was given | Use the explicit command form (`/ios-code-review:review-ios ...`) or rephrase closer to "review my iOS app" / "audit for App Store readiness" |
| "ios team review" ran standard mode instead of team mode | Team mode requires the exact phrase "ios team review" (case-insensitive) or `--team`; generic phrases like "team review" or "full audit" default to standard by design | Use the exact phrase or pass `--team` explicitly |
| Team mode aborted immediately | Scope resolved to under 30 Swift files, which is below the team-mode floor | Use standard mode instead, or point `--team` at a larger scope |
| All findings are `[R?]` instead of `[R]` | No RUNTIME/ASC evidence source was available (no simulator, no App Store Connect artifacts) | Provide a bootable simulator and/or ASC metadata in the dispatch context; `[R]` is reserved for `SOURCE`/`BUILD` evidence on purpose — this is not a bug |
| Report says "RUNTIME checks unverified" | No simulator was available, or `xcodebuild` hit its first-run license prompt | Run `sudo xcodebuild -runFirstLaunch` once locally, confirm a simulator exists with `xcrun simctl list devices available`, then re-run |
| A launch-path finding stays `[R?]` after the simulator pass | By design: that crash class launched cleanly on the Simulator in every recorded case | Launch a Release build on a physical device running the oldest iOS your users run, cold and with restored state |
| Findings don't cite any local documentation | No local knowledge-base path was given in the dispatch prompt, or the findings rest on your code alone and need no citation | Pass the path to your own notes/vault directory in the prompt: the reviewer reads it alongside the built-in Apple sources and cites it where a finding rests on it |
| Report never appears, only a short pointer message | The report was oversized, so the reviewer wrote it to the file named in that message | Open that path — final chat messages truncate around 60KB |
| A review or a team scope is reported as not completed or declined | The reviewer ended without a report, was stopped on purpose, or a safeguard declined the request. The orchestrator retries once (never after a deliberate stop), then reviews the scope itself, or, after a declined request, reports it as not reviewed | Re-run the review on the same scope when you want another attempt |
| Nothing visible after "Dispatching senior-ios-reviewer" | Subagents run in the background; the orchestrator is re-invoked only when the reviewer completes (typically 15-25 min in standard mode) | Wait for the completion notification. If the session was interrupted, re-run the review on the same scope |
| Team review says a seam finding is unresolved | Should not happen — the manual requires every cross-scope note to be resolved before the final report | Re-run team mode; if it recurs, file an issue with the partition table from the run |

## The 12 review dimensions across 4 tiers

### Tier 1 — App Review Blockers (must pass for submission)

| # | Dimension | Examples |
|---|---|---|
| 1 | App Store Rejection Risk | Top 10 rejection causes with frequencies (Guidelines 1-5), device-only launch crashes, current SDK/toolchain gate, age-rating questionnaire, Sign in with Apple, UIWebView, IAP + StoreKit 2 lifecycle, AI data-sharing disclosure (5.1.2(i)), UGC/anonymous chat (1.2), Live Activities anti-spam (4.5.3), 4.3(b) saturated categories, EU DMA |
| 2 | Privacy & Data Protection | Privacy manifest + full Required Reason API code table (incl. the App-Group `1C8F.1` gotcha), ATT timing/UX, purpose strings, tracking domains, third-party SDK manifests, policy-vs-wire drift check, account deletion, GDPR/CCPA |
| 3 | Entitlements & Info.plist | Entitlement-to-feature fit, export compliance (`ITSAppUsesNonExemptEncryption`), code-signing diagnostics (ITMS-90034/90046), arm64/binary-size upload gates, `UIBackgroundModes`, `CFBundleURLTypes`, scene manifest |
| 4 | Security | Keychain, ATS, certificate pinning, screenshot protection, OSLog `.private`, biometric auth, hardcoded secrets |

### Tier 2 — High-Yield Static Quality (reviewer flags)

| # | Dimension | Examples |
|---|---|---|
| 5 | Human Interface Guidelines | NavigationStack, Liquid Glass adoption + legibility (iOS 26), semantic colors, SF Symbols, alerts, layout direction, app icon (dark + tinted variants, Icon Composer), launch screen, localization |
| 6 | Accessibility | VoiceOver (incl. `.onTapGesture` invisibility, `.combine` swallowing interactive children), Dynamic Type, contrast, touch targets, Reduce Motion, Voice Control, `performAccessibilityAudit` integrity, Accessibility Nutrition Labels, WCAG 2.1 AA + 2.2 |
| 7 | SwiftUI / UIKit Patterns | `@Observable`, views that must update but are skipped, `NavigationStack`, `.task {}`, `LazyVStack`, `#Preview`, `UIViewRepresentable` cleanup, launch-path view type size and depth (the device-only stack-exhaustion launch crash) |
| 8 | Deep Linking & Extensions | Universal links, AASA, `.onOpenURL`, App Clip budget, NSE, widgets, share/action extensions |

### Tier 3 — Engineering Quality (does not affect submission verdict)

| # | Dimension | Examples |
|---|---|---|
| 9 | Swift Language Quality | API design, no force-unwraps, error handling, value vs reference, deprecated APIs, changed test expectations |
| 10 | Concurrency Safety | `@MainActor`, `Sendable`, structured concurrency, cancellation, Swift 6 language mode / `SWIFT_STRICT_CONCURRENCY`, TSan (scheme-level) |
| 11 | Performance & Memory | Launch time, retain cycles, view perf, image handling, BGTaskScheduler, app size |

### Tier 4 — Platform Opportunity (advisory only)

| # | Dimension | Examples |
|---|---|---|
| 12 | Platform Integration Depth | Widgets, Spotlight, App Intents, Haptics, Live Activities, Quick Actions, Context Menus, Drag & Drop, TipKit |

## Evidence classes

Every finding states its evidence basis. The agent will **not** issue `[R]` (rejection) from `RUNTIME` or `ASC` evidence — it uses `[R?]` (marked "verified" with reproduction steps when the simulator pass confirmed it) and explicitly states what verification is needed.

| Class | What it proves |
|---|---|
| `SOURCE` | Provable from reading code (force-unwraps, missing privacy manifest, hardcoded secrets) |
| `BUILD` | Requires compiled artifact (entitlement signing, binary scan, app size, SDK version gate) |
| `SERVER` | Requires external system (AASA validation, push payload, backend) |
| `ASC` | Requires App Store Connect data (privacy labels, age rating, screenshots, metadata) |
| `RUNTIME` | Requires device/simulator (crashes, safe areas, contrast, haptics, Dynamic Type layout) — marked `RUNTIME (verified)` when the reviewer reproduced it on the simulator; a simulator pass never clears the launch-path stack-exhaustion crash, which shows on physical devices |

## Severity: tag and grade

The tag says what Apple is likely to do:

| Tag | Meaning |
|---|---|
| `[R]` | REJECTION: will cause App Store rejection. Must fix. SOURCE/BUILD evidence only. |
| `[R?]` | LIKELY REJECTION: probable rejection that needs verification, or was reproduced at RUNTIME (verified). |
| `[W]` | WARNING: a likely reviewer flag, or any P0-P2 defect without a higher tag. |
| `[~]` | RECOMMENDATION: an improvement; nothing graded above P3. |

The grade says what the defect does to the people using the app:

| Grade | Meaning |
|---|---|
| P0 | Crash, data loss, privacy or security breach, broken build |
| P1 | A break or regression a person reaches on a realistic path |
| P2 | A real defect on a narrow path |
| P3 | Polish or a test gap |
| none | No failing path was traced (metadata, a disclosure, an unverified risk) |

## Verdicts

The agent produces **two independent verdicts**, and each names the findings that set it. A check nobody ran holds neither.

**Submission Verdict** (rejection risk, Dimensions 1-8):
- **READY**: 0 `[R]`, 0 `[R?]`, 0-2 `[W]`
- **LIKELY READY**: 0 `[R]`, 1-2 `[R?]`, 0-2 `[W]`
- **FIX BEFORE SUBMITTING**: 0 `[R]`, 3+ `[W]` or 3+ `[R?]`, or an open launch-path `[R?]`
- **WILL BE REJECTED**: 1+ `[R]` confirmed from `SOURCE`/`BUILD`

A launch-path `[R?]` is filed only when the change adds or hides a launch-stack cost the reviewer can name: a wrapper, observer or modifier at or above the scene root or the first screen's root, even with a green guard; a red guard, a raised guard budget, or a type dropped from what the guard measures; or growth inside a launch-path body, helper views included, unless a measuring guard that covers it is green. It holds an App Review submission until a Release build launches on a physical device, and never holds a TestFlight upload.

**Engineering Verdict** (the worst defect grade in any dimension):
- **STRONG**: P3 only, or nothing
- **ACCEPTABLE**: at least one P2, no P0 or P1
- **NEEDS WORK**: any P0 or P1

An app can be `READY` for submission and `NEEDS WORK` for engineering: those are different concerns, and the agent keeps them separate on purpose. Tier 3-4 findings never affect the submission verdict.

**Whole-project and team reviews** weigh P2 by density, because some P2 is certain at that size: with no P0 or P1, 0-2 is STRONG and 3-5 ACCEPTABLE; 6 or more, or a fundamental pattern missing project-wide, is NEEDS WORK. Above 100 files the P2 count is normalized per 100 files; team mode does the same with the `[W]` count behind the submission verdict and counts a pattern finding (the same issue across many files) once. `[R]`, `[R?]`, P0 and P1 count in full at any size. Team reports show the raw and the normalized figures.

## Components

| Type | Name | Purpose |
|---|---|---|
| Skill | `review-ios` | User-invoked entry point; gathers Apple-specific scope and either dispatches the standard reviewer or acts as team lead per the `ios-team-lead` manual |
| Agent | `senior-ios-reviewer` | Reviewer that runs both modes, reads code + project artifacts, runs static tooling and the simulator verification pass, and returns findings. Used directly in standard mode and as the sub-agent in team mode |
| Agent | `ios-team-lead` | Team-lead operating manual. Read and executed by the orchestrator in team mode — never dispatched as a subagent (the plugin keeps orchestration in the main session). Covers partitioning, the parallel-wave dispatch contract, the runtime-verification pass, the mandatory seam review, and consolidation with normalized verdicts |
| Reference | `references/dimensions/` | The 12 per-dimension check tables, one file per dimension. The reviewer's system prompt keeps an INDEX (tier, core risks, selection rules) and mandates reading the files in play for each review; the reviewer lists the files it read in its report header |

## Tool access

The agent is **read-only by design**. It has:

| Tool | Purpose |
|---|---|
| `Read`, `Grep`, `Glob` (or `grep`/`find` via Bash) | Read Swift files, Info.plist, entitlements, privacy manifest, schemes |
| `Bash` | Run `swiftlint`, `periphery`, `xcodebuild analyze`, `xcrun simctl`; write an oversized report, a build log or simulator screenshots to a scratch directory outside the project |
| `TaskStop` | Stop a long build the harness moved to the background, so it does not outlive the review |
| `WebSearch`, `WebFetch` | Check latest Apple guideline updates |
| `mcp__XcodeBuildMCP__*` (optional) | The runtime verification pass — simulator build/run/test/screenshot/snapshot — when [XcodeBuildMCP](https://xcodebuildmcp.com) is configured |

It does **not** have `Edit`, `Write`, or `Agent` access (scratch files outside your project, such as an oversized report, a build log or simulator screenshots, are the only files it writes). Findings are advisory — the orchestrator (your main Claude session) applies them based on your selection.

## Optional enhancements

The plugin works fine with just the built-in tools, but the review gets stronger with:

- **[XcodeBuildMCP](https://xcodebuildmcp.com)** — enables the full simulator runtime-verification pass (build/run/test/screenshot/snapshot). Without it the agent falls back to `xcodebuild`/`xcrun simctl` via Bash, or static-only review.
- **A local iOS knowledge base** — any directory of reference docs (Obsidian vault, markdown repo, WWDC notes). Tell the agent where it is in the dispatch prompt and it will read the relevant files alongside the canonical Apple sources and cite one where a finding rests on it.

Neither is required — the plugin's own `references/dimensions/` files plus the reviewer's built-in list of Apple sources cover every dimension on their own.

## Why a plugin instead of a skill?

This repo previously shipped a standalone `SKILL.md` (469 lines loaded inline into your conversation). The plugin architecture is a strict upgrade:

1. **Fresh context** — the reviewer runs in an isolated subagent that has never seen the conversation that wrote the code. No pattern blindness.
2. **No model pin** — the session chooses the reviewer's model per dispatch.
3. **Read-only enforcement** — the agent has Read but not Edit/Write. Impossible to "accidentally fix" code mid-review.
4. **Clean orchestration** — the skill gathers project context (Info.plist, entitlements, targets, privacy manifest) and passes it to the agent. The old skill expected the main agent to do all of this itself.

## License

MIT. See [LICENSE](LICENSE).

## Credits

Built by [TheMizeGuy](https://github.com/TheMizeGuy). Backed by the [Claude Code](https://claude.com/claude-code) plugin system.
