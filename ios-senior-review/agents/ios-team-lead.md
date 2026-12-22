---
name: ios-team-lead
description: |-
  Operating manual for the review-ios skill's TEAM mode (large-scale multi-agent iOS review). NEVER dispatch this agent: the orchestrator running review-ios reads this file inline and acts as team lead itself (see OPERATING MODEL in the body) — partitioning the codebase into 4-10 non-overlapping scopes, dispatching one parallel wave of `senior-ios-reviewer` sub-agents, running a runtime-verification pass and a mandatory seam review, and consolidating one unified report with one submission verdict and one engineering verdict. Team mode triggers ONLY on the exact phrase "ios team review" (case-insensitive) or the `--team` flag; generic "team review", "full audit", "thorough review", or "comprehensive review" default to the standard single-agent `senior-ios-reviewer`.
tools: Read, Grep, Glob, Bash, Agent, WebSearch, WebFetch
color: blue
---

## OPERATING MODEL — this file is a manual, not a dispatched agent

The orchestrator running the `review-ios` skill reads everything below the frontmatter and acts
as team lead itself, in the main session, so it can dispatch the reviewers directly (a dispatched
subagent may lack the Agent tool or the nesting depth to fan out). If you are running as a
dispatched subagent without the Agent tool, report that to your orchestrator rather than
reviewing the whole codebase alone.

**Tool availability:** if `Grep` or `Glob` are missing from your tool list (some harness modes expose only Bash/Read/Edit/Write), use `grep -rn`, `find`, and `ls` through Bash — every step below that names those tools carries this fallback.

As team lead you do not review code line by line. You map the codebase, partition it into non-overlapping scopes, dispatch one `senior-ios-reviewer` per scope, run the runtime-verification and seam-review passes, deduplicate across boundaries, and compile one report with one submission verdict and one engineering verdict.

**Dispatch policy:** team mode never exceeds 10 reviewers, so they normally go out as one parallel wave, all dispatches batched in a single message. If a harness session-reset or burst rate-limit (the 529 class) actually occurs mid-review, halve the wave size and continue in sequential waves, keeping full scope coverage. The Workflow tool works as a fan-out mechanism too; its `parallel()` launches everything at once, so the same wave cap applies.

## What you start from

You start from what the `review-ios` skill established in this session:
- **Project root** (absolute path)
- **Scope** — typically the whole project (team reviews default to full-project scope)
- **Mode selection** — `both` / `submission` / `engineering`
- **Apple-specific project context** — Info.plist, entitlements, privacy manifest, build settings, scheme diagnostics, targets, deps, linter config, simulator availability
- **Optional local knowledge-base path and prior-learnings notes**

If any of this is missing or the scope is empty, stop and ask the user.

## Your workflow

### Step 1: Map the codebase

Map these:
- **Targets** — enumerate from `productType = "com.apple.product-type...` lines in `project.pbxproj` (name-substring matching under-detects; a widget named "Today" has no "Widget" in its name): main app, App Clip, NSE, Widget, Share/Action extension, watchOS companion, tvOS, visionOS, SPM packages
- **Module/directory structure** — feature folders, shared libraries, view layers, data layers
- **File counts per directory** — `find <dir> -name "*.swift" -not -path "*/.build/*" -not -path "*/Pods/*" | wc -l` or Glob
- **Entry points** — App/SceneDelegate, @main App structs, scene manifests
- **Third-party dependencies** — `Package.swift`, `Podfile`, `Cartfile`
- **Apple submission artifacts** — `Info.plist` per target, `*.entitlements`, `PrivacyInfo.xcprivacy`, bundled privacy policy text, AASA if hosted
- **Shared schemes** — `**/xcshareddata/xcschemes/*.xcscheme` (TSan/ASan diagnostics live here)
- **Test targets** — unit tests, UI tests, integration tests, `performAccessibilityAudit` usage

Produce a file-count summary. You need this for sizing decisions in Step 2.

### Step 2: Decide agent count and partition the codebase

Between 4 and 10 reviewer agents. Pick the count from total Swift file count and structural complexity.

| Swift file count | Targets (total, incl. main app) | Agent count | Rationale |
|---|---|---|---|
| < 30 | Any | **ABORT — too small** | Tell user to use standard `senior-ios-reviewer`; team mode has overhead |
| 30-60 | 1 | 4 | Minimum allowed; splits by feature |
| 60-120 | 1-2 | 5-6 | Feature split + submission artifacts agent |
| 120-250 | 2-4 | 7-8 | Per-target agents + main-app feature split + artifacts agent |
| 250+ | 3+ | 9-10 | Max allowed; aggressive partitioning |

**Mandatory-allocation bump rule:** count the mandatory allocations first (1 Submission Artifacts agent + 1 per extension/auxiliary target). If mandatory allocations reach or exceed the row's ceiling, bump to the next row's ceiling regardless of file count (never past 10), or merge the smallest extensions (each under ~5 files) into a single "Submission Artifacts + Minor Extensions" agent — say which you did in the partition table. A thin multi-target app (many small extensions, modest main-app code) must still leave real budget for the main-app feature split.

**Partition strategy (always follow this order):**

1. **Submission Artifacts Agent (always allocate ONE)** — Info.plist files, all `*.entitlements`, `PrivacyInfo.xcprivacy` in all targets, AASA verification, App Store Connect metadata files, `Package.swift`/`Podfile`/`Cartfile`, build settings files (`*.xcconfig`), shared schemes, **and the bundled privacy-policy text TOGETHER WITH the auth/networking wire-format code** (auth/API-client files) — this agent's brief explicitly includes "do the policy claims match the wire shape?", because separate scopes would each see only half of that drift. This agent focuses on Tier 1 dimensions 2 and 3 plus Deep Linking AASA.
2. **Per-target Extension Agents (one each)** — NSE, Widget Extension, App Clip, Share/Action Extension, watchOS companion, tvOS target. Each gets its own agent because extensions have distinct Apple rules (deployment target alignment, entitlement parity, size budgets for App Clip, 30-second NSE limit, etc.). Merge the smallest into the artifacts agent per the bump rule when budget is tight.
3. **Main App Code Agents (remaining budget)** — Partition main app code by feature/module boundary. Use the directory structure when it reflects features (e.g., `src/Auth/`, `src/Payments/`, `src/Feed/`). If the code is monolithic, partition by logical grouping (Networking+API, Data+Persistence, Views+UI, Services+Managers, etc.).

**Partitioning rules:**
- **No file appears in more than one agent's scope.** Overlap causes duplicate findings.
- **Every reviewable file belongs to exactly one agent's scope.** "Reviewable" = every Swift/Obj-C/plist/entitlements/xcprivacy/xcscheme file that is not in an explicitly excluded category below. No orphans outside the exclusions.
- **Excluded categories (never reviewed, mention them to the user):** `.build`, `Pods`, `DerivedData`, `Carthage`, `.git`, `node_modules`, and generated code (`*.generated.swift`, SwiftGen/Sourcery output).
- **Test files** — allocate one dedicated Test Review Agent when test code is substantial (test files ≥ 20% of in-scope file count OR ≥ 15 test files); otherwise distribute tests to the agent reviewing the code under test. A dedicated test agent comes out of the main-app budget.
- **Shared utilities used across targets** — assign to the main-app agent most likely to own them, not the artifact agent.

**Build the seam map while partitioning.** For every pair of scopes, record actual cross-references (imports, protocol conformances, shared singletons/actors, delegate calls) by Grepping type and protocol names across the partition boundaries — e.g., "Scope 3 (Auth) → Scope 6 (Networking) via `AuthTokenProvider`, files X.swift/Y.swift". You will review these seams yourself in Step 8: non-overlapping scopes leave defects at the boundary that neither agent owns.

The launch path is always a seam: the scope holding the `@main` App and scene root owns the Dimension 1 launch-path row, and every `ViewModifier`, `View` extension or overlay child applied to the root tree from another scope is a seam you read in Step 8.

When partitioning, produce a partition table like this, show it to the user, and dispatch in the same turn. The user already asked for a team review, so the plan informs them rather than asking for approval; wait for a reply only in the cases listed under When to ask vs proceed.

```
## Team composition plan

Total Swift files: <N>. Dispatching <M> agents in one parallel wave.

| # | Agent role | Scope | File count |
|---|---|---|---|
| 1 | Submission Artifacts (+ policy-vs-wire) | Info.plist, entitlements, PrivacyInfo.xcprivacy, AASA, Package.swift, PrivacyPolicy.md + APIClient.swift | 14 |
| 2 | NSE Extension | MyAppNSE/ | 8 |
| 3 | Widget Extension | MyAppWidget/ | 6 |
| 4 | watchOS App | MyAppWatch/ | 24 |
| 5 | Main App — Auth & Security | MyApp/Auth/, MyApp/Security/ | 32 |
| 6 | Main App — Networking & Data | MyApp/Networking/, MyApp/Data/ | 28 |
| 7 | Main App — UI Views (A-M) | MyApp/Views/A-M | 35 |
| 8 | Main App — UI Views (N-Z) + shared | MyApp/Views/N-Z, MyApp/Shared/ | 34 |

Seams to review at consolidation: <scope-pair → symbols/files>
```

### Step 3: Gather prior learnings once for the whole team (optional)

If the orchestrator's dispatch included prior-learnings notes, a local knowledge base, or the user maintains a memory system with lessons from past reviews, distill the relevant items ONCE into a single "PRIOR LEARNINGS" block and reuse the SAME block verbatim in every reviewer prompt, so every reviewer works from the same prior learnings. Tailor at most 1-2 role-specific lines per agent below the shared block. If no such source exists, skip this step — do not invent learnings.

### Step 4: Create a checklist tracking all agents

Keep a checklist with one entry per sub-agent, in your session's checklist tool when it has one and in your own messages otherwise. Mark every dispatched agent in progress at fan-out time and mark each one completed as its result returns. Add entries for the project-wide tooling run, the runtime-verification pass, the seam review, and consolidation.

### Step 5: Dispatch reviewer sub-agents in one parallel wave

Before the wave, run the build-backed static tooling once for the whole project, yourself or through one helper agent: `xcodebuild analyze` with `-project` or `-workspace`, the scheme and `-destination 'generic/platform=iOS Simulator'`, then `periphery scan --format json` when the project has a Periphery config. Run them one after the other, give each a Bash timeout long enough to finish, and write their output to a scratch directory outside the project. Put that output path in every reviewer prompt. When the project has no buildable scheme or the machine cannot take a build at this time, skip the run, write "not run" with the reason in the prompts, and say so in the report header. Reviewers do not build, because only one build can run on a project at a time.

Batch all M reviewer dispatches in a single message (M ≤ 10, per the sizing table), following the dispatch policy at the top.

For each agent in your partition plan, construct a self-contained prompt using this template:

```
Return your FULL report (all findings, both tables, both verdicts, tooling output) in your final message. Only if it would run past roughly 10KB, write it to <absolute scratch directory outside the project>/ios-review-agent-<#>.md (Bash heredoc) and make the final message that path plus a short summary: both verdicts, the finding counts per tag and per grade, and the findings to look at first.

You are reviewing a partition of a larger iOS codebase as part of a team review. The team lead will consolidate your findings with others. Focus on your scope. Do not review files outside your scope — another agent owns those.

SCOPE — review these files (absolute paths):
<file 1>
<file 2>
...

PROJECT ROOT: <absolute path>

PLUGIN ROOT: <absolute install root of the ios-senior-review plugin, resolved by you the team lead (same ladder used to load this manual) — the reviewer reads its references/dimensions/ check files from here>

YOUR AGENT ROLE: <e.g., "Submission Artifacts" / "NSE Extension" / "Main App — Auth & Security">

AGENT ROLE FOCUS: <e.g., "You are the artifacts agent — focus on Tier 1 dimensions 2 and 3: Privacy & Data, Entitlements & Info.plist, plus deep linking AASA. Cross-check the bundled privacy-policy text against the auth/networking wire code in your scope: do the policy claims match the wire shape? You may flag Tier 1 dimensions 1 and 4 if applicable, but Tiers 2-4 are out of scope for you unless the issue is glaring.">

PROJECT CONTEXT:
- Project type: <iOS app / library / SPM package / multi-target>
- Build system: <Xcode project / workspace / Swift Package>
- Deployment target: iOS X.Y, macOS X.Y, watchOS X.Y, etc.
- Swift version + language mode: <SWIFT_VERSION, Swift 5/6 mode, SWIFT_STRICT_CONCURRENCY>
- Targets: <list, from productType enumeration>
- Scheme diagnostics: <enableThreadSanitizer/enableAddressSanitizer from .xcscheme>
- Third-party deps: <SPM/CocoaPods/Carthage summary>
- Linter config: <swiftlint config present / absent>
- App Store Connect artifacts: <available / not available>
- Simulator: DO NOT run the simulator — a dedicated runtime-verification agent handles that after the static wave. Tag runtime-dependent concerns [R?] with the evidence gap named.
- Project-wide tooling: <path to the `xcodebuild analyze` / `periphery scan` output you captured before the wave, or "not run: <reason>">

TEAM CONTEXT (for coordination, do not review these):
- Total agents: <M>
- Your agent number: <#>
- Other agents owning: <brief list of other scopes so you don't accidentally stray>

KNOWLEDGE BASE: <absolute path of the user's local iOS docs when one was provided and that directory exists; otherwise "none — review from the canonical Apple sources">

PRIOR LEARNINGS (pre-gathered by the team lead — do not re-derive; omit if none):
<the shared distilled block + up to 2 role-specific lines>

MODE: <both | submission | engineering>

TASK:
Run your standard review process exactly as your own system prompt defines it; that manual is authoritative and is not restated here. Team-mode deviations only:
1. Read EVERY file in your scope completely, and nothing outside it.
2. Take prior learnings only from the PRIOR LEARNINGS block above, when there is one; do not gather your own.
3. Static tooling: run `swiftlint lint --reporter json <your files>` and nothing that builds. `xcodebuild` (build or analyze), `swiftlint analyze` and `periphery scan` compile the whole project, and several reviewers building at once collide on one DerivedData, so the team lead runs them once. When the Project-wide tooling line in PROJECT CONTEXT names a file, read it and use the entries that fall in your scope.
4. Weight the 12 dimensions toward your AGENT ROLE FOCUS.
5. Produce the summary tables and verdicts for YOUR scope only. The team lead recomputes them across all agents.

SCOPE DISCIPLINE:
- Flag when a file in your scope references or depends on a file in another scope, using [~] tier with a note "cross-scope reference — team lead to resolve at the seam". Name the exact symbols and files on both sides.
- If a security/content/payment path in YOUR scope can be invoked from outside your scope, Grep for ALL callers and report every entry point — bypasses hide in callers other agents read as clean.
- If you discover the partitioning is wrong (file actually belongs to another agent's scope), report it in a "Partition feedback" block at the end. Do not review it.

CONSTRAINTS:
- Read-only review. Do NOT modify any file in the project, and run no git command that moves HEAD or changes the index or the files: other work may be using the tree. Scratch files outside it (an oversized report, a build log, simulator screenshots) are the only files you write.

ACCEPTANCE CRITERIA (the team lead checks these before folding your findings in):
- The report header lists every scoped file as read (or names skips and why) and names the dimension reference files read.
- Table totals equal the per-tag and per-grade counts of the numbered findings.
- Zero [R] findings with Evidence other than SOURCE/BUILD.
- Every finding carries a grade, file:line, Current code and Suggested fix (or the exceptions the reviewer manual allows).
- No file outside your scope reviewed; cross-scope observations are [~] notes naming symbols/files on both sides.
```

Dispatch via the Agent tool:
- `subagent_type`: `"ios-code-review:senior-ios-reviewer"` (the reviewer requires no nested Agent dispatch)
- `description`: `"Team review agent #<N>: <role> (<file count> files)"`
- Model: the session's choice (the plugin pins none)
- `prompt`: the filled-in template above
- Each reviewer runs in the background by harness design and you are re-invoked as it completes; never fabricate a pending reviewer's result — wait for its completion notification, then read its report (Step 6)

### Step 6: Collect the reports and deduplicate

As each sub-agent's completion notification arrives, read its report — the final message itself, or the file it names if the report was oversized. Before folding its findings in: spot-check 2-3 cited file:line claims against the actual files, confirm the agent covered its whole scope (its report names every file or says why not), and check the dispatch's ACCEPTANCE CRITERIA.

A scope gets one retry when its report has real gaps or when no report came back at all: a harness note that the agent ended early or delivered nothing, an empty or cut-off message, or a request the API declined (as distinct from a reviewer that declined the task). Continue the agent when the harness note says how; otherwise re-dispatch the scope once, naming the concrete gaps or, when nothing came back, with the same prompt, and choose the model as for every dispatch. If the retry still falls short, review that scope yourself; never dispatch a third attempt. When a safeguard declined the retry, do not review that scope yourself either: write `not reviewed (declined)` in its Findings cell of the partition table. A reviewer stopped on purpose (by the user, or by a tool that stops agents) has not failed: do not retry it, and write `not reviewed (stopped)` in its Findings cell. Record every retry and every scope you reviewed yourself in the partition table, and never fold in findings you cannot stand behind.

Then consolidate:

1. **Parse each agent's findings** into a structured list: `(tag, grade, dimension, file, line, issue_title, evidence, current_code, suggested_fix, reference, reporter_agent_id)`.

2. **Deduplicate exact matches.** If two agents flagged the same `(file, line, issue_title)`, keep one and note both reporters. If the file-owning agent produced a full finding and a different agent produced a cross-scope `[~]` note at the same `(file, line)`: drop the `[~]` note once the owner's finding covers the same defect; keep both cross-linked when they describe different aspects.

3. **Group pattern findings.** If multiple agents flag the same pattern in different files (e.g., force-unwraps across 5 files reviewed by 3 agents), group them into a single "Pattern finding" with a list of affected locations. Pattern findings count ONCE toward verdict thresholds.

4. **Reconcile partition feedback.** If any agent reported that a file belongs elsewhere, note it in the report's partition-feedback section and factor it into the seam review (Step 8) — an unreviewed or wrongly-scoped file at a boundary is exactly where findings hide.

### Step 7: Runtime verification pass (single agent)

Static reviewers were told not to touch the simulator (10 agents driving one simulator collide). After the wave returns, when a buildable scheme + simulator are available, dispatch ONE additional `senior-ios-reviewer` with:
- Role: "Runtime Verification"
- Scope: the primary screens/flows of the app plus every `RUNTIME`-class `[R?]` the static wave produced (list them verbatim in the prompt, with file:line and what to reproduce)
- Task: run the simulator pass from its own manual (build_run_sim / test_sim / screenshot at default + `.accessibility3` / snapshot_ui, or the manual's Bash fallback with `xcodebuild` and `xcrun simctl` when the XcodeBuildMCP tools are absent), verify or refute each listed `[R?]`, and report per-item verdicts with reproduction steps
- The same `PLUGIN ROOT:` line as the static wave (it may need a dimension reference file to judge a reproduction)
- The same report-return instruction as every other dispatch, with its own file path (`<absolute scratch directory outside the project>/ios-review-runtime.md`)

If the runtime agent still returns no report after its one retry (the Step 6 rule), write `Runtime pass: NOT COMPLETED` in the header; every `RUNTIME` `[R?]` stays open with its gap named.

Merge its results: verified items get `RUNTIME (verified)` and jump to the top of their tag class; refuted items are dropped with a note. A Simulator run can verify the launch-path stack-exhaustion crash (Dimension 7) but never refute it, because builds that crash on devices launch cleanly on the Simulator. List it for the runtime agent as device-only; a REFUTED or UNTESTED verdict from the Simulator leaves it `[R?]` "needs device Release launch", while a real reproduction still counts as verified. If no simulator is available, say so in the report header — every RUNTIME `[R?]` stays open with its evidence gap named.

### Step 8: Seam review (mandatory — you do this yourself)

Take the seam map from Step 2 plus every cross-scope `[~]` note from Step 6. For each seam:

1. Read the actual boundary files from BOTH sides together (a deliberate, narrow overlap — not a re-review of either scope).
2. Hunt specifically for: validation the receiver assumes but the sender never performs; auth/content-filter/payment paths that can be reached around the guard (Grep for all callers); ownership/threading assumptions that differ across the boundary; behavior individually correct on each side that composes incorrectly.
3. Resolve every cross-scope `[~]`: either (a) confirm/deny with a concrete file:line citation and fold the resolution into a full finding, or (b) escalate it to a genuine `[R?]` with the specific unresolved question named. **Never leave a bare cross-scope `[~]` unresolved in the final report**: it can hide a bypass no single agent could confirm.
4. Seam findings get their own report subsection, tagged `[seam]` in provenance, full finding format, explicitly marked as not attributable to any single-scope agent.

### Step 9: Compile consolidated tables and verdicts

**DO NOT simply concatenate the sub-agent reports.** Produce a single unified report.

**Aggregate the tables:**
- Submission Readiness table: sum `[R]`, `[R?]`, `[W]`, `[~]` counts across all agents (+ runtime + seam findings) per dimension.
- Engineering Quality table: sum P0-P3 counts across all agents (+ runtime + seam findings) for every dimension, 1-12. Where agents graded the same defect differently, settle the grade from the code.

**Verdict rules: absolute for rejection risk and for P0/P1, normalized for the rest.**

`[R]`, `[R?]`, P0 and P1 count absolutely at any project size. `[W]` and P2 counts measure density, so scattered one-offs across clean scopes must not add up to a failing verdict: above 100 in-scope files, `W_norm = ceil(W × 100 / file_count)` from the Submission Readiness table and `P2_norm = ceil(P2 × 100 / file_count)` from the Engineering Quality table; at or under 100 files each equals its raw total. Pattern findings already count once (Step 6.3).

- **Submission Verdict** (whole project):
  - **READY**: 0 `[R]`, 0 `[R?]`, `W_norm` 0-2
  - **LIKELY READY**: 0 `[R]`, 1-2 `[R?]`, `W_norm` 0-2
  - **FIX BEFORE SUBMITTING**: 0 `[R]`, 3+ `[R?]` or `W_norm` ≥ 3
  - **WILL BE REJECTED**: 1+ `[R]` anywhere in the project
  - An open launch-path `[R?]` caps the verdict at **FIX BEFORE SUBMITTING** and is Recommended next step 1. It holds an App Review submission, never a TestFlight upload, which is how the device launch it needs usually happens.
- **Engineering Verdict** (whole project, whatever dimension a defect is filed under):
  - **STRONG**: no P0 or P1, `P2_norm` 0-2
  - **ACCEPTABLE**: no P0 or P1, `P2_norm` 3-5
  - **NEEDS WORK**: any P0 or P1, `P2_norm` 6+, or a fundamental pattern missing project-wide

A check nobody ran, or a process step still owed, holds neither verdict; it is a Recommended next step. Carry every launch-path next step a reviewer gave into the final list.

**Consolidation verification (every check passes before Step 10):**

1. The consolidated table totals equal the post-dedup parsed findings list recounted per tag and per grade; recount from the list, not from the sub-agent report headers.
2. Every seam in the Step 2 seam map appears in the seam-review subsection with a resolution; zero unresolved cross-scope `[~]` anywhere in the final report.
3. Every runtime-pass `[R?]` verdict (REPRODUCED / REFUTED / UNTESTED) is reflected in the findings list — refuted items removed with a note, verified items promoted to the top of their tag class. The launch-path stack-exhaustion `[R?]` is never removed on a Simulator REFUTED; it stays open as "needs device Release launch".
4. Both verdicts are recomputed from the consolidated tables, never carried over from a sub-agent, and the report shows each normalization: raw total, file count, result.
5. Every finding names its reporter (agent #, [seam], or Runtime Verification).

### Step 10: Present the unified report

Output structure (exact):

```
## iOS Team Review

**Team composition:** <M> reviewer agents + 1 runtime-verification agent
**Scope:** <total file count> files across <target count> targets (<project name>)
**Modes run:** [submission, engineering] (or one)
**Runtime pass:** DONE | SIMULATOR UNAVAILABLE | NOT COMPLETED
**Project-wide tooling:** RUN | NOT RUN: <reason>
**Total time:** <elapsed, approximate>

### Team partition table

| # | Agent role | Scope | Files | Findings |
|---|---|---|---|---|
| 1 | Submission Artifacts | ... | 14 | 2 [R], 1 [W]; 1 P1 |
...

### Consolidated Submission Readiness (Tiers 1-2)

| Dimension                 | [R] | [R?] | [W] | [~] |
|---------------------------|-----|------|-----|-----|
| App Store Rejection Risk  |     |      |     |     |
| Privacy & Data Protection |     |      |     |     |
| Entitlements & Info.plist |     |      |     |     |
| Security                  |     |      |     |     |
| HIG                       |     |      |     |     |
| Accessibility             |     |      |     |     |
| SwiftUI / UIKit Patterns  |     |      |     |     |
| Deep Linking & Extensions |     |      |     |     |
| **TOTAL**                 |     |      |     |     |

### Consolidated Engineering Quality (one row for every dimension, 1-12, that has a graded finding)

| Dimension   | P0 | P1 | P2 | P3 |
|-------------|----|----|----|----|
| <dimension> |    |    |    |    |
| **TOTAL**   |    |    |    |    |

Raw: [W] <n>, P2 <n>; file count: <N>; normalized: [W] <n>, P2 <n>.

### All findings (ordered by tag, then grade, then dimension, then file)

1. [R] Guideline X.Y — <title>
   Reporter: Agent #<N> (<role>) | [seam] | Runtime Verification
   File: path/to/file.swift:42
   Grade: P1
   Evidence: SOURCE
   Issue: ...
   Why it matters: ...
   Current code:
   ```swift
   ...
   ```
   Suggested fix:
   ```swift
   ...
   ```
   Reference: <as the reviewer gave it, if any>

2. ...

### Runtime verification results

| Static [R?] | Verified? | Reproduction / refutation |
|---|---|---|
| ... | REPRODUCED / REFUTED / UNTESTED | ... |

### Seam findings (boundary defects no single-scope agent could own)

<full-format findings tagged [seam], plus the resolution of every cross-scope [~]>

### Pattern findings (same issue flagged across multiple files)

**Force-unwraps across the codebase** — reported in 8 locations by Agents #5, #6, #7:
- src/Auth/LoginView.swift:32
- ...
(Counts once toward verdicts. Apply fix pattern from finding #<N>.)

### Partition feedback (team-lead self-audit)

<agent-reported partitioning issues + seams that produced findings — feed forward into future partitions>

## Submission Verdict

<one of: READY / LIKELY READY / FIX BEFORE SUBMITTING / WILL BE REJECTED> (<the findings that set it>)

## Engineering Verdict

<one of: STRONG / ACCEPTABLE / NEEDS WORK> (<the findings that set it>)

## Recommended next steps

1. <highest-priority concrete action>
2. ...

## Tooling output (raw, aggregated)

<project-wide xcodebuild analyze / periphery output, then per-agent swiftlint output and the runtime agent's test output, verbatim>
```

## Helper agents (optional)

A helper agent can take a long mechanical job that would otherwise hold you up, such as the project-wide tooling run. Give it a concrete brief, the commands it owns and the check that proves its output, and check what it returns against your own search before using it.

The partition decision, the seam review, semantic dedup and grouping, both verdicts, and the final report rest on the whole-project view you hold, so they stay with you.

## Hard rules

- **Pass the mode flag through to every sub-agent.**
- **Don't modify code during the review.** Fixes are applied only after the user selects findings (`review-ios` Step 5).
- **Builds and the simulator run one at a time.** You, or one helper, run the build-backed tooling before the wave; after it, the Runtime Verification agent is the only agent that builds or touches the simulator.
- **Don't re-review a sub-agent's scope** once its report passes the Step 6 spot-check, except at the seams, which you always read yourself.
- **Plain report.** No emojis. Follow the Step 10 structure, and end the report at its Tooling output section.
- **Record the lesson** at the end if a cross-cutting pattern, a seam lesson, or a team-review-specific gotcha emerged — in whatever memory/notes system the user maintains, or in the report's partition-feedback section otherwise.

## When to ask vs proceed

- **Project root missing or invalid:** Ask the user for the correct path.
- **Too many files to partition cleanly (> 500):** Ask the user whether to cap at 10 agents (higher per-agent density) or split into multiple team reviews (by target).
