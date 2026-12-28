# Changelog

All notable changes to this repository will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## Unreleased

- Corrected guideline numbers, which the reviewer prints with a rejection finding: screenshots that do not show the app are 2.3.3 (was 2.3.7), placeholder content is 2.1(a) and a wrong category 2.3.5 (both were 2.3), health data is 5.1.3 and 1.4.1 beside 5.1.1, and the Screen Time check cites 2.5.1 instead of the Kids Category (1.3).
- Corrected: a reason code that does not fit defaults shared in an app group is not what Apple's upload error ITMS-91056 reports. The code is still wrong, and the reviewer still says so.
- Corrected: a health or medical app declares in App Store Connect whether it is a regulated medical device. The check used to ask for an indicator inside the app.
- New in `tests/`: a small sample app, twelve changes to it (eight with a planted fault, four clean), the answers, two scripts that run and score a review, and the reports of three runs. The reviewer stopped all 24 planted faults and none of the 12 clean changes, after one change that was meant to be clean had been mended: it had found a real fault there. On twelve real changes, judged from the diff alone, it stopped 17 of 32 faults in four runs and no clean change. The text of 0.5.0, measured the same way, stopped 20 of 32, although the reviewer opened only files that are the same in both.
- The README shows a real report, the test results, what you install and what you type, what the reviewer needs and how long a review takes.
- Keep notes for the reviewer in your project's `CLAUDE.md` or `AGENTS.md`. The README used to name a file inside the installed plugin, which an update leaves behind.
- The links for 0.3.0 and 0.2.0 at the end of this file now lead to their commits. Those two versions were never published as releases.

## 0.5.0 -- 2026-12-22

- The reviewer is about a third of its former length. It judges each changed line, follows it to its callers and tests, and no longer reads every scoped file to the end, writes and tests patches, or repeats findings in count tables. P3 findings take one line each.
- Reviews are static unless the brief says the machine may build or run a simulator. `references/runtime-pass.md` holds that part. The XcodeBuildMCP tools are gone from the agent: without a way to set the session's project they could not build one.
- A launch-path change is a finding only where the project does not already launch an optimized build on a cut stack.
- Findings carry a grade; `[R]` and `[R?]` mark rejection risk alone. `[W]` and `[~]` are gone, and so are the count thresholds of the submission verdict.
- `pr <number>` works, and a pull request is compared with its own base branch.
- The brief says what the change is for, what is proven, what is already settled and what the machine may run. After a review that is a step in the session's own work, the session goes on under the project's rules instead of asking which findings to apply.
- Apple facts come from the installed SDK, the JSON behind Apple's documentation pages and the live App Review Guidelines, in place of the table of page names.
- Corrected checks: control size (44 pt is the default, 28 pt the minimum), App Clip limits, login services (4.8), certificate pinning, typed throws, `NSPredicate`, on-demand resources, `canOpenURL`, the scene life cycle that the iOS 27 SDK requires, `UIRequiresFullScreen`, iPad tab bars, the EU commission, and the stack sizes at which a launch crash shows.
- In a blind comparison on eight real defects and four clean changes, two runs of each text, the reviewer stopped 12 of 16 defects (0.4.0: 9), gave its top verdict to a real defect once (0.4.0: twice), and stopped no clean change.
- The team lead's manual is now `references/team-mode.md`, not an agent.
- `references/local-sources.md` is read when it exists, for notes of your own.

## 0.4.0 -- 2026-12-21

Adaptation of the private 0.4.0.

- The engineering verdict follows the worst real defect, whatever dimension it is filed under. Every finding carries a grade: P0 (crash, data loss, privacy or security breach, broken build), P1 (a break or regression on a realistic path), P2 (a real defect on a narrow path), P3 (polish or a test gap), or none when no failing path was traced. Any P0 or P1 means NEEDS WORK, and STRONG needs P3 only or nothing. The Engineering Quality table counts grades for every dimension instead of `[W]` counts for Tiers 3-4. The submission verdict still follows the rejection-risk tags.
- Both verdicts name the findings that set them, and a check nobody ran holds neither: it becomes a recommended next step.
- A launch-path `[R?]` needs a stack cost the reviewer can name, in place of every launch-path change without a device launch on record. Three conditions earn one: a wrapper, observer or modifier at or above the scene root or the first screen's root; a red guard, a raised guard budget or a type dropped from what the guard measures; or a large inline subtree, a long new modifier chain, or any added modifier, stored property or helper level inside a launch-path body that no green measuring guard covers. Small additions count because real launch crashes came from nesting that grew in helper views over many small changes. An open one holds an App Review submission and never a TestFlight upload, which is how the device launch it needs usually happens.
- Praise is no longer a finding type. A report ends with at most two lines on what was checked and held.
- An Apple page, a WWDC session or a knowledge-base file is cited only when the finding rests on it and the reviewer read it in that run. A finding proved from the project's own code needs no citation; App Review findings still carry the guideline number.
- Reviewers run no git command that moves HEAD or changes the index or the files, because other work may be using the same tree. The standard dispatch prompt gains a `CHANGE UNDER REVIEW` line with the exact `git diff` command for `diff`, `staged` and `pr` scopes. On a diff, the engineering verdict counts only what the change introduces or worsens.
- New checks: SwiftUI views that must update but are skipped (observation scope, equality keys, write order) in Dimension 7, and existing test expectations a diff changes in Dimension 9. Dimension 9 drops its access-control row.
- Whole-project and team reviews weigh P2 by density, per 100 files above 100 files. `[R]`, `[R?]`, P0 and P1 count in full at any size.
- The reviewer ends with a short check before it returns: every field present, tables recounted, both verdicts recomputed from them.
- The plugin-cache fallback looks inside the version folder, where Claude Code keeps installed plugins.
- The instructions are about 12% shorter. The worked example, the anti-pattern list and the rules that were stated twice are gone, and a team dispatch points at the reviewer's own manual instead of restating it.
- The private text was compared blind with its 0.3.12 on eight real defects and four clean changes, four runs of each version: the reviewer stopped 20 of 32 defects (14 before), gave its top verdict to a real defect 3 times (13 before), and stopped no clean change. The comparison was not repeated on this copy.

## 0.3.12 -- 2026-12-21

Adaptation of the private 0.3.12.

- `pr` scope tries `origin/main` and `origin/master` before the local `main` and `master`. A local default branch is often far behind the remote, and diffing against it pulled hundreds of unrelated files into the review.

## 0.3.11 -- 2026-11-09

Adaptation of the private 0.3.11: an audit of every prompt file against Anthropic's migration guidance for the newest Claude models, which read instructions closely and apply them as written.

### Harness mismatches

- `TodoWrite` is gone from both agents' tool lists, the skill's `allowed-tools` and the prose, because current Claude Code does not offer it by default. The team lead keeps its agent checklist in whatever checklist tool the session has, or in its own messages.
- The reviewer has `TaskStop`. Claude Code can move a long Bash command to the background, and a build moved there could outlive the review. The reviewer gives builds a timeout long enough to finish, waits for a backgrounded command instead of starting a second copy, and stops what it started before it returns.
- The runtime pass spells out its Bash path for projects without the XcodeBuildMCP tools: `xcodebuild` into a scratch `-derivedDataPath`, `xcrun simctl` to boot, install, launch and take screenshots, and only the UI tests that cover the scope. When that is not possible either, the header says `simulator pass=UNAVAILABLE (no XcodeBuildMCP tools)`.

### Defects

- Team reviewers do not build. Up to ten reviewers running `xcodebuild analyze` at the same time collided on one DerivedData and queued behind each other. The team lead, or one helper, runs `xcodebuild analyze` and `periphery scan` once before the wave and passes the output path in a `Project-wide tooling` line; reviewers run only `swiftlint lint` on their own files, the runtime-verification agent is the only agent that builds after the wave, and the report header gains `Project-wide tooling:`.
- Team verdicts normalize each verdict's own `[W]` count: the submission verdict from the Tiers 1-2 table, the engineering verdict from the Tiers 3-4 table. A single combined count let engineering warnings fail the submission verdict.
- An oversized report goes to the path the dispatch names, or to a scratch directory outside the reviewed project, with one file per team reviewer and per runtime agent. Every file a reviewer writes (the report, a build log, a derived-data folder, simulator screenshots) stays outside the project, so none of them turns up in the next `diff`-scope review.
- The SwiftLint Analyze recipe is one Bash command that builds into a scratch `-derivedDataPath` and reads the log from there. It does not write `xcodebuild.log` into the working directory and does not `clean` the developer's build products.
- An inline standard review reads `agents/senior-ios-reviewer.md` as its manual, since the skill alone does not carry the report format, the dimension rules or the verdict formulas.
- Run times match measured runs: a standard review typically takes 15-25 minutes and a team review 45 minutes or more.

### Fit with how current Claude models read instructions

- A reviewer that returns no report (stopped early, delivered nothing, an empty or cut-off message, or a request the API declined) gets one retry in both modes. Standard mode then runs the review inline, or, after a safeguard refusal, tells you the review was declined. Team mode hands the scope to the team lead and never dispatches a third attempt; a scope whose retry was declined is marked `not reviewed (declined)`. A reviewer stopped on purpose, or one that reports an empty scope, is not retried. `Runtime pass:` gains `NOT COMPLETED`.
- The reviewer does not stop to ask, since its final message is its only channel. An empty scope returns at once with a one-line message; an unclear scope or a missing project root is derived, stated in the report header and reviewed, without widening a file list it was given.
- "Show code" states its exceptions: a finding with nothing to quote writes `Current code: none`, a `[+]` takes no fix, and a secret value is never copied into a report but quoted as `<redacted>`. Demo-account credentials are confirmed, not copied.
- The summary beside an oversized report carries both verdicts, the per-tag finding counts and the findings to read first, in place of a fixed word cap.
- The team lead shows the partition plan and dispatches in the same turn: the plan informs, it does not ask for approval.
- The `KNOWLEDGE BASE` dispatch line says "none" when no local knowledge base exists, instead of being left out.
- Helper-agent suggestions are trimmed: the skill's helper for context gathering is removed, and the team lead's helper note covers only a long mechanical job such as the project-wide tooling run.
- A known-answer replay ran against 0.3.10: three real bug-fix cases from an iOS app were hidden and the reviewer reviewed the code as it stood before each fix. On the newest Claude model it named the defect in all three cases and followed the report format in every run.

## 0.3.10 -- 2026-10-10

- Version parity with the private 0.3.10, which removed the Serena MCP tools and the "activate serena" steps from its copy of the agents and the skill. This copy never carried them: it already maps the project and traces callers with Glob, Grep and Read, so the prompts here are unchanged.

## 0.3.9 -- 2026-10-04

- Wording pass on the prompts. The team-lead manual now matches how team mode runs: it starts from what the `review-ios` skill established in the session ("What you receive from the orchestrator" is now "What you start from"), asks the user when the project root is missing, limits "don't modify code" to the review itself because the session applies the fixes the user selects, and drops a bare issue number from the rate-limit fallback (the 529 class stays).
- The reviewer's list of banned phrases is restated as one positive line: lead with the finding, no emojis, end the report at its Tooling output section. Dimension 2 drops its "Be thorough" line, and the skill states the sequential-fallback duration (20-100 minutes) directly.

## 0.3.8 -- 2026-09-29

- New check for a device-only launch crash: SwiftUI running the main thread out of stack during the first render. Three consumers add up: AttributeGraph naming any attribute type of 8,192 B or more (the Swift runtime demangler it calls recurses once per nested generic level), `ModifiedContent` nesting decoded from mangled names in device Release builds, and native `_makeView` depth from modifiers wrapped around the root. Dimension 7 explains how to trace the launch path across files, which fixes work (nominal boundaries, closure-storing boundary views, observers mounted as a sibling) and which don't, and how to build a runtime-measuring guard with a positive control. A boundary view does not shrink what it holds, `some View` helpers are not boundaries, and only presenters that do not anchor to a source view move to the zero-size sibling.
- Dimension 1 (2.1): a launch-path change, or a diff that raises a launch guard's budget, needs a Release build launched on a physical device running the oldest iOS the app's users run, cold and with restored state. Debug suites, Release on the Simulator and archives all pass on trees that crash.
- An open launch-path `[R?]` caps the submission verdict at FIX BEFORE SUBMITTING. A Simulator runtime pass can verify but never refute it, in standard and team mode, and in team mode the launch path is always a seam.

## 0.3.6 -- 2026-09-25

- The session chooses the reviewer's model: no model version or "strongest available" wording remains in the skill, the agents, the manifests, or the README.
- Reviewers return their full report in the final message and write a file only when a report is oversized; the blackboard report contract and the ultracode executor section are gone.
- The skill's "Execution mode" section is now "Dispatch or inline": a small standard review can run inline under the same read-only discipline. The team lead's helper-agent note is short, and its restatements collapse to one statement with its reason (a dispatched team lead may lack the Agent tool or the nesting depth to fan out).
- Removed the "What you do NOT do" lists from both agents; the two unique items (review only what you read; no wholesale rewrites) moved into Hard rules.

## 0.3.5 -- 2026-09-15

- Correct the delegation rationale: Agent access depends on runtime tool grants and nesting depth. Keep the established orchestration paths, tool grants, and model/effort policy.

## 0.3.4 -- 2026-09-02

- Version realigned to track the private source's 0.3.4, which withdrew a dispatch-routing clause that 0.3.3 had added there. This adaptation runs the reviewer on the session model and never carried that clause, so there is no content change here.

## 0.3.3 -- 2026-09-01

### Changed

- **Harness alignment:** current Claude Code runs every subagent in the background and has no foreground option, so the "run in foreground / do NOT run in the background" dispatch instructions in `SKILL.md` and `agents/ios-team-lead.md` were replaced with the real contract: wait for the completion notification, never fabricate a pending reviewer's result, then read the blackboard. README gained a matching troubleshooting row.
- **Tool-availability fallback:** some harness modes expose no `Grep`, `Glob`, or `TodoWrite` tool. The skill and both agents now state the Bash fallback (`grep -rn` / `find` / `ls`, checklist kept in the agent's own messages) once, so no step stalls on a missing tool.
- **Descriptions trimmed to triggers:** the `review-ios` skill description no longer summarizes the dispatch workflow (every trigger phrase and the exact team-mode trigger rule were kept); the `ios-team-lead` description now leads with "NEVER dispatch this agent"; the multi-line `<example>` blocks were removed from both agents' description frontmatter. All three cut resident listing cost and remove the shortcut where an orchestrator follows the description instead of the body.
- The orchestrator's pre-presentation validation gate now also checks the report header's `Dimension refs read:` line (or the reviewer's explicit unavailable note).
- Wording: "both agents are pinned / fresh-context" corrected to describe the one dispatched reviewer (the team-lead manual is never dispatched).

## 0.3.2 -- 2026-07-05

- Version realigned to track the private source's executor-doctrine v2 release. The mirrored content does not include the private orchestration sections that release touched -- no content change here.

## [0.3.1] - 2026-07-05

### Changed

- **No model pin anywhere.** Removed the last `model: fable` references from `plugin.json`, `marketplace.json`, both agent frontmatters, `SKILL.md`, and the README/CHANGELOG prose. Both agents now explicitly inherit the session model — always the strongest available Claude — with no dated model ID anywhere in the repo.
- **Fable-edge dispatch hardening ported from the maintained source:** the standard-mode and team-mode dispatch prompts now carry a `PLUGIN ROOT:` line so the reviewer can resolve `references/dimensions/` at runtime regardless of install path; team-mode reviewer dispatches carry explicit ACCEPTANCE CRITERIA the team lead checks before folding in findings, with one re-dispatch on a failed gate; team-mode consolidation adds a 6-point verification checklist (table totals, seam resolution, runtime verdicts, `W_norm` math, recomputed verdicts, reporter attribution) that must pass before the final report is presented.
- Docs refresh: README gains a `references/dimensions/` row in the Components table, a Walkthrough section (install → invoke → output shape → apply → verify), and a Troubleshooting table; corrected the "Optional enhancements" list to only name tools the shipped agent frontmatter actually declares (XcodeBuildMCP, local knowledge base); LICENSE copyright holder corrected to the maintainer's GitHub identity.

## [0.3.0] - 2026-07-03

### Added

- **Runtime verification pass** — the reviewer drives a real simulator via XcodeBuildMCP when available (build/run, UI tests incl. `performAccessibilityAudit`, screenshots at default + `.accessibility3` Dynamic Type, UI snapshots), verifying or refuting its `RUNTIME`-class `[R?]` findings. Verified reproductions are marked `RUNTIME (verified)`; `[R]` stays reserved for `SOURCE`/`BUILD` evidence. Falls back to `xcodebuild`/`xcrun simctl` via Bash, or static-only with the gap named.
- **Durable blackboard reports** — every dispatch carries a `BLACKBOARD:` path; the reviewer writes its full report there via Bash heredoc before returning (final messages truncate around 60KB), and the orchestrator reads the file with citation spot-checks rather than trusting a truncated message.
- **Mandatory seam review in team mode** — the team lead builds a seam map at partition time, reads every scope boundary from both sides after the wave returns, and resolves every cross-scope note instead of leaving it open; the Submission Artifacts agent additionally cross-checks bundled privacy-policy claims against the actual networking/auth wire code.
- **Dedicated runtime-verification agent in team mode** — exactly one agent drives the simulator after the static wave (parallel reviewers do not touch it), re-testing every flagged `RUNTIME` `[R?]`.
- 2025-2026 review-reality refresh: Required Reason API code table for all 5 categories (incl. the App-Group `1C8F.1` vs `CA92.1` ITMS-91056 gotcha), 5.1.2(i) third-party-AI disclosure specifics, 4.3(b) saturated/low-effort categories, 4.5.3 Live Activities anti-spam, new age-rating tiers (4+/9+/13+/16+/18+) and questionnaire gate, current SDK/toolchain upload gate, arm64/binary-size upload gates, code-signing ITMS diagnostics, EU DMA notarization + commission notes, Accessibility Nutrition Labels, Liquid Glass HIG checks (adoption, legibility, icon variants), StoreKit 2 lifecycle sub-checks, ATT timing/UX sub-checks, export compliance (`ITSAppUsesNonExemptEncryption`), placeholder-content/category checks, FamilyControls conditional block, `.onTapGesture`/`.combine` VoiceOver traps, `performAccessibilityAudit` handler-integrity check, Swift 6 language-mode check, top-10 rejection table with frequency estimates.
- Scope resolution hardening: `diff` now includes untracked new files (`git ls-files --others`); `pr` walks a 4-way merge-base ladder (main/master, local/origin) and stops instead of silently diffing worktree-vs-index; directory scope includes plist/entitlements/xcprivacy; explicit vendored-dir post-filtering; targets enumerated by `productType`; TSan/ASan read from `.xcscheme` (they are not build settings); argument validation for malformed flags.

### Changed

- **One dispatch story.** Team mode: the orchestrator itself acts as team lead, reading `agents/ios-team-lead.md` as an operating manual — a team-lead subagent is never dispatched (plugin-namespaced dispatch strips the Agent tool at runtime). Reviewer sub-agents go out in ONE parallel wave (≤10, batched in a single message); halved sequential waves only after an observed session-reset/rate-limit. All previous "sequential dispatch" language removed; team-mode wall clock is now ~15-30 min (20-100 min only under the sequential fallback).
- **Team verdict aggregation normalized** — `[R]`/`[R?]` remain absolute; `[W]` thresholds apply per 100 files above 100 files and pattern findings count once, so large projects aren't failed by scattered one-off warnings. The report prints both raw and normalized numbers.
- Team-mode floor documented consistently at 30+ Swift files (sweet spot 100+); sizing table clarifies target semantics and gains a mandatory-allocation bump rule and a numeric test-agent threshold.
- Corrected tooling recipes: `swiftlint analyze` two-step compile-log flow; full `xcodebuild analyze` invocation with `-project`/`-workspace` and `-destination`.
- SwiftLint/periphery/xcodebuild guidance, evidence classes, per-finding template, and tables updated throughout for the new runtime evidence flow.
- Plugin manifest and marketplace descriptions updated; author contact set to the public address.

## 2026-07-02

- Synced plugin content from the maintained source: Fable 5 model line throughout, agent fan-out bounded by the dispatch budget (≤10/wave), refreshed knowledge-base counts, removed stale references.

## [0.2.0] - 2026-04-14

### Added

- **Team mode** — new `ios-team-lead` agent (Opus 4.6) for large-codebase reviews. When triggered, the team lead maps the codebase, decides on 4-10 reviewers, partitions the project into non-overlapping scopes, dispatches `senior-ios-reviewer` sub-agents sequentially, and consolidates all findings into a single unified report with one submission verdict and one engineering verdict. Best for codebases with 50+ Swift files, multi-target projects, or pre-App-Store-submission audits.
- `--team` flag on the `review-ios` skill and natural-language trigger via the exact phrase "ios team review" (case-insensitive). Generic phrases like "team review", "full audit", or "thorough review" do NOT activate team mode — this is intentional to avoid accidentally dispatching a 20-100 minute multi-agent review.
- Team composition table in the consolidated output (partition plan, file counts, per-agent finding totals).
- Pattern-finding grouping in team-mode output — when the same issue appears across multiple agents' scopes (e.g., force-unwraps in many files), consolidated into one entry with affected locations rather than duplicated per file.
- Cross-scope reference handling — agents flag when a file in their scope depends on a file in another agent's scope; team lead surfaces these in the final report.
- Plugin `license: "MIT"` field in `plugin.json`.

### Changed

- Reviewer agent description now explicitly frames authoritative sources (Apple App Review Guidelines, HIG, WCAG, Swift.org API Design Guidelines, WWDC sessions, Apple documentation) as the default citation targets. Local knowledge bases remain supported but optional — cited only if the orchestrator confirms one exists.
- MCP integrations (serena, Context7, GoodMem) explicitly documented as optional — the plugin works fine with just Read/Grep/Glob/Bash/WebSearch/WebFetch, and each MCP enhances the review when available.
- Skill orchestrator updated to dispatch either `ios-senior-review:senior-ios-reviewer` (standard) or `ios-senior-review:ios-team-lead` (team mode) based on flag/trigger detection.

### Removed

- References to specific local vault sizes ("88 files"), specific local vault paths, and specific GoodMem space UUIDs. The plugin no longer assumes any particular local knowledge base layout — users bring their own (optional) resources and tell the agent where they are via the dispatch prompt.

## [0.1.0] - 2026-04-14

### Changed

- **BREAKING**: replaced the standalone `SKILL.md` (loaded inline into the main Claude conversation) with a proper Claude Code plugin containing an orchestrator skill and a dedicated Opus 4.6 subagent. Old `SKILL.md` consumers must reinstall as a plugin (see README install section).

### Added

- `ios-senior-review` plugin (under `ios-senior-review/`)
- `review-ios` skill: scope resolution, Apple-specific context gathering (`Info.plist`, `*.entitlements`, `PrivacyInfo.xcprivacy`, build settings, targets, third-party deps, linter config), `--mode submission|engineering|both` flag, and dispatch of the reviewer subagent
- `senior-ios-reviewer` agent: Opus 4.6, read-only tools (Read, Grep, Glob, Bash, TodoWrite, WebSearch, WebFetch, optional serena MCP, optional Context7 MCP, optional GoodMem MCP), simulates BOTH the Apple App Review team AND a senior Apple platform engineer
- 12 review dimensions across 4 tiers: Tier 1 (App Review blockers — rejection risk, privacy, entitlements, security), Tier 2 (high-yield static quality — HIG, accessibility, SwiftUI/UIKit patterns, deep linking & extensions), Tier 3 (engineering quality — Swift language, concurrency safety, performance & memory), Tier 4 (platform integration depth, advisory)
- 5 evidence classes (`SOURCE` / `BUILD` / `SERVER` / `ASC` / `RUNTIME`) with strict rules forbidding `[R]` rejection findings from `RUNTIME` or `ASC` evidence (uses `[R?]` with explicit evidence-gap callout instead)
- 5-level severity tags (`[R]` rejection / `[R?]` likely rejection / `[W]` warning / `[~]` recommendation / `[+]` praise)
- Two independent verdicts: Submission Verdict (READY / LIKELY READY / FIX BEFORE SUBMITTING / WILL BE REJECTED) and Engineering Verdict (STRONG / ACCEPTABLE / NEEDS WORK)
- Marketplace manifest at `.claude-plugin/marketplace.json` for one-step `claude plugin marketplace add` install

### Removed

- Standalone `SKILL.md` from repo root (replaced by the plugin structure under `ios-senior-review/`)

### Why the change

Three upgrades from the standalone-skill architecture:

1. **Fresh context** — the reviewer runs in an isolated subagent with no view of the conversation that wrote the code. No pattern blindness.
2. **Forced Opus 4.6** — the agent is pinned to `model: opus` regardless of main session model.
3. **Read-only enforcement** — the agent has Read/Grep/Glob/Bash/WebSearch but NOT Edit/Write/Agent. Impossible to "accidentally fix" code mid-review.

[0.3.1]: https://github.com/TheMizeGuy/ios-code-review/releases/tag/v0.3.1
[0.3.0]: https://github.com/TheMizeGuy/ios-code-review/commit/ce02b81b2781b4b539605f26f058b34288d68047
[0.2.0]: https://github.com/TheMizeGuy/ios-code-review/commit/b384b978f16cd56f9032047c6d8b55a671b013ce
[0.1.0]: https://github.com/TheMizeGuy/ios-code-review/releases/tag/v0.1.0
