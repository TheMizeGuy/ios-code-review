---
name: review-ios
description: |-
  Use this skill when the user asks for an iOS / Swift / SwiftUI / UIKit code review, says "review my iOS app", "check my Swift code", "audit this for App Store readiness", "will Apple reject this?", "TestFlight review", "pre-submission review", "iOS engineering review", or wants a review covering App Store compliance, privacy, entitlements, security, HIG, accessibility, SwiftUI patterns, deep linking, concurrency, or performance. Two modes: STANDARD (default) and TEAM, which activates ONLY on the exact phrase "ios team review" (case-insensitive) or the `--team` flag — generic "team review", "full audit", or "thorough review" alone do NOT activate team mode.
argument-hint: '[path | file | "diff" | "staged" | "pr" | "all"] [--mode submission | --mode engineering] [--team]'
allowed-tools: Bash, Read, Grep, Glob, Edit, Write, Agent
---

# iOS Senior Review

You coordinate a senior iOS code review: determine the scope, gather Apple-specific project context, and run one of two modes:

- **Standard review** (default) — dispatch `ios-code-review:senior-ios-reviewer` directly via the Agent tool. Single-agent review, fastest, best for small-to-medium codebases or narrow scopes.
- **Team review** ("ios team review" / `--team`) — YOU act as the team lead, following `agents/ios-team-lead.md` as your operating manual: map the codebase, partition into 4-10 non-overlapping scopes, dispatch `senior-ios-reviewer` sub-agents in parallel waves, run the runtime-verification and seam-review passes, consolidate into one unified report. No team-lead subagent is ever dispatched (the plugin keeps orchestration in the main session; Agent access depends on runtime grants and nesting depth). Best for whole-project audits, multi-target projects, or pre-submission audits (30+ Swift files; 100+ is the sweet spot).

Both modes run App Review Simulation and Senior Engineering Review by default, controllable via `--mode`.

**Tool availability:** if `Grep` or `Glob` are missing from your tool list (some harness modes expose only Bash/Read/Edit/Write), use `grep -rn`, `find`, and `ls` through Bash — every step below that names those tools carries this fallback.

## Dispatch or inline

Standard mode dispatches `senior-ios-reviewer` by default, on whichever model the session picks. When the scope is small enough that a fresh-context reviewer adds little, you can run the standard review inline instead: read `agents/senior-ios-reviewer.md` below its frontmatter (resolved the same way as the team-lead manual in Step 4) and follow it as your own manual, read-only until the user selects findings to apply. Team mode always dispatches.

## Step 1: Parse arguments and detect team trigger

The user passed an argument string (may be empty). Three parts:

1. **Scope** — first non-flag token (path, file, `diff`, `staged`, `pr`, `all`). If more than one non-flag token is present, use the first and tell the user the rest were ignored.
2. **Mode flag** — optional `--mode submission` or `--mode engineering`. If `--mode` is missing its value or the value isn't exactly one of those two, default to both and say so. Default: both.
3. **Team flag** — optional `--team`. Default: standard (single-agent).

Ignore unrecognized flags and mention which ones were ignored.

### Natural-language team trigger

Team mode also activates from natural language, but **ONLY on the exact phrase "ios team review"** (case-insensitive), as in "do an iOS team review" or "ios team review all". Everything else is standard mode, including "team review", "do a team review of my iOS app", "full audit", "thorough review" and "deep review", so that nobody gets a multi-agent run they did not ask for. When such a phrase leaves you unsure, run standard and offer the other: "Running standard review. If you want team mode (4-10 reviewers in a parallel wave, typically 45 minutes or more), say 'ios team review' or add `--team`."

### Scope resolution

| Argument | Meaning | How to resolve |
|---|---|---|
| (empty) or `diff` | Uncommitted + staged + NEW files | Union of `git diff --name-only HEAD` and `git ls-files --others --exclude-standard`, filtered to `*.swift`/`*.h`/`*.m`/`*.mm`/`*.plist`/`*.xcprivacy`/`*.entitlements` — plain `git diff` never shows untracked files, and "review my new file before I commit" is the most common diff-scope request |
| `staged` | Only staged (tracked changes; new files must be `git add`ed to appear) | `git diff --cached --name-only` filtered |
| `pr` | Diff vs default branch | Try in order, each with `2>/dev/null`: `git merge-base HEAD origin/main`, `git merge-base HEAD origin/master`, `git merge-base HEAD main`, `git merge-base HEAD master` (remote first: a local default branch is often far behind). If ALL four fail, STOP: tell the user no default branch was found and ask them to name one — never fall back to a bare `git diff` (an empty substitution silently diffs worktree-vs-index, a different question) |
| `<file>` | Single file | The path itself, after verifying it exists |
| `<directory>` | All reviewable files in dir | Glob `<dir>/**/*.{swift,h,m,mm,plist,entitlements,xcprivacy}`, then discard any result whose path contains `/Pods/`, `/Carthage/`, `/.build/`, `/DerivedData/`, or `/node_modules/` regardless of gitignore state (vendored deps are sometimes committed) |
| `all` | Entire project | Same pattern + post-filter from the project root |

For **App Store submission readiness** reviews, default to `all` even if the user passed `diff` — Apple reviewers don't see your diff, they see the whole app. Tell the user you're expanding scope and why.

If the resolved file list is **empty**: tell the user, suggest a different scope, stop.

If it's **>100 files**: tell the user the count. In STANDARD mode, ask whether to continue (iOS reviews benefit from full project context but cost more). In TEAM mode, 100+ files is the sweet spot — proceed.

**Team mode scope handling:**
- Team mode always uses a broad scope. If the user passed `diff`, `staged`, `pr`, a single `<file>`, or a `<directory>` with `--team`, expand to `all` automatically and tell the user why (partitioning across 4-10 agents needs whole-project breadth). Exception: a `<directory>` that already contains 50+ Swift files — ask whether to scope the team review to that directory or expand to the whole project.
- If the (possibly expanded) scope is under 30 Swift files, team mode ABORTS — tell the user it's below the floor, and run standard review instead unless they object. 30-99 files: proceed without asking. 100+: the sweet spot.

## Step 2: Find the project root and Apple-specific artifacts (run in parallel)

Gather these in a single message with parallel tool calls:

1. **Project root** — Run `git rev-parse --show-toplevel` (Bash). Then locate the `.xcodeproj` or `.xcworkspace` or `Package.swift`.
2. **Info.plist files** — Glob for `**/Info.plist`, post-filtered per the exclusion rule above. Read each found. For `<directory>` scope, glob within the scoped directory (plus the target's own plist if identifiable) — don't pull unrelated targets' artifacts into a scoped review.
3. **Entitlements files** — Glob for `**/*.entitlements`. Read each.
4. **Privacy manifests** — Glob for `**/PrivacyInfo.xcprivacy`. Read each. Note targets MISSING manifests.
5. **Package.swift / Podfile / Cartfile** — Read whichever exists; identify third-party deps.
6. **Build settings** — Read `*.xcodeproj/project.pbxproj` or `.xcconfig` files. Note: `SWIFT_VERSION`, `IPHONEOS_DEPLOYMENT_TARGET`, `SWIFT_STRICT_CONCURRENCY` / Swift language mode, `SWIFT_TREAT_WARNINGS_AS_ERRORS`. Enumerate targets from `productType = "com.apple.product-type...` lines — target-name substrings under-detect extensions.
7. **Shared schemes** — Glob for `**/xcshareddata/xcschemes/*.xcscheme`. Read each; extract `enableThreadSanitizer` / `enableAddressSanitizer` from the `TestAction`/`LaunchAction` elements (these are scheme-level diagnostics — there is no `ENABLE_THREAD_SANITIZER` key in pbxproj/xcconfig).
8. **Localization** — Glob for `*.xcstrings` and `*.strings` to know if String Catalogs are in use.
9. **CI / linter config** — Glob for `.swiftlint.yml`, `.periphery.yml`, `Mintfile`, `.github/workflows/*.yml`.
10. **Simulator availability** — `xcrun simctl list devices available | head -20` (Bash). Pass the result to the agent so it knows whether the runtime verification pass is possible.

If `git` is unavailable (not a repo) and the user asked for a diff-based scope, fall back to `all` and tell the user.

## Step 3: Construct the agent prompt

The reviewer starts with a fresh context and does not see this conversation, so bake everything into one self-contained prompt. In team mode the team-lead manual's Step 5 template replaces this one, filled from the same Step 2 context.

Resolve the plugin's install root first (same ladder as Step 4's team-mode item 1); the reviewer reads its `references/dimensions/` check files from it:

```
Return your FULL report (all findings, both tables, both verdicts, tooling output) in your final message. Only if it would run past roughly 10KB, write it to <absolute file path outside the project: in this session's scratchpad when it has one, otherwise in a new directory under $TMPDIR> (Bash heredoc) and make the final message that path plus a short summary: both verdicts, the finding counts per tag and per grade, and the findings to look at first.

PROJECT ROOT: <absolute path>

PLUGIN ROOT: <absolute install root of the ios-senior-review plugin — references/dimensions/ lives here>

PROJECT CONTEXT:
- Project type: <iOS app / iPadOS / watchOS / tvOS / visionOS / library / SPM package>
- Build system: <Xcode project / Xcode workspace / Swift Package>
- Deployment target: iOS X.Y, macOS X.Y, watchOS X.Y, etc.
- Swift version + language mode: <SWIFT_VERSION, Swift 5/6 mode, SWIFT_STRICT_CONCURRENCY value or "default">
- Targets found (by productType): <main app>, <App Clip>, <NSE>, <Widget Extension>, <watchOS companion>, etc.
- Entitlements per target: <list — actual values, not just presence>
- PrivacyInfo.xcprivacy: <present in main / missing in <target> / not found>
- Info.plist highlights: <NSUserTrackingUsageDescription, UIBackgroundModes, CFBundleURLTypes, NS*UsageDescription strings, ITSAppUsesNonExemptEncryption>
- Scheme diagnostics: <enableThreadSanitizer/enableAddressSanitizer per shared scheme, test target name>
- Third-party deps: <SPM packages / CocoaPods / Carthage>
- Localization: <String Catalogs used / .strings files / hardcoded strings detected>
- Linter config: <swiftlint / periphery / none>
- Simulator: <available (device list) / unavailable — runtime pass impossible>
- App Store Connect artifacts available: <yes / no — if no, scope verdict accordingly>

KNOWLEDGE BASE: <absolute path of the user's local iOS docs/notes when one was provided and that directory exists; otherwise "none — review from the canonical Apple sources">

MODE: <both | submission | engineering>

SCOPE — review these files:
<absolute path 1>
<absolute path 2>
...

CHANGE UNDER REVIEW: <for `diff`, `staged` or `pr`, the exact `git diff` command that shows it, base commit included, plus the untracked files; otherwise "none, review the files as they stand">

TASK:
Run your standard review process exactly as your own system prompt defines it, on every file in scope read completely: the dimension files in play (resolved via PLUGIN ROOT above), the static tooling, and the runtime verification pass when a simulator is available. Return the report in the format it sets.
<any question this review must answer or severity scale the caller uses; omit when there is none>

CONSTRAINTS:
- Read-only review. Do NOT modify any file in the project, and run no git command that moves HEAD or changes the index or the files: other work may be using the tree. Scratch files outside it (an oversized report, a build log, a derived-data folder, simulator screenshots) are the only files you write.
```

## Step 4: Dispatch

**Standard mode** — use the Agent tool:
- `subagent_type`: `"ios-code-review:senior-ios-reviewer"` (the reviewer requires no nested Agent dispatch)
- `description`: `"Senior iOS review of N files (mode: <mode>)"`
- Model: the session's choice (the plugin pins none)
- `prompt`: the prompt constructed in Step 3
- The Agent tool runs the reviewer in the background and re-invokes you when it completes — there is no foreground option. Wait for that completion notification; never fabricate, predict, or poll for the reviewer's result. Then continue with Step 5 from its report.

**Team mode** — you act as the team lead yourself, in the main session, where the Agent tool is available for the reviewer wave (a dispatched team lead may lack it or the nesting depth to fan out).

1. **Load the team lead's operating manual** — read everything after the frontmatter (the second `---`) of `agents/ios-team-lead.md`, resolved in this order:
   - `${CLAUDE_PLUGIN_ROOT}/agents/ios-team-lead.md` (the plugin's own install root — preferred)
   - If that variable is unset in your context: Glob your Claude Code plugin cache for `**/ios-senior-review/*/agents/ios-team-lead.md` (or `**/ios-code-review*/*/agents/ios-team-lead.md`) and take the newest match
   - Last resort: the `agents/` directory of wherever this plugin repository was cloned
   Never assume one hardcoded absolute path — installs and dev checkouts live in different places.
2. **Execute the manual's Steps 1-10** as written: map + partition (show the partition table and seam map to the user, then dispatch without waiting for a reply), the optional gathering of prior learnings, the agent checklist, the one project-wide build-backed tooling run, the reviewer wave, the spot-check of each report, the single Runtime Verification agent, the seam review you do yourself, consolidation, and the unified report.

Reviewer sub-agents complete in the background by harness design and you are re-invoked as each one lands: keep the user informed at every step (partition plan before the wave, per-agent gate results as they arrive, runtime and seam results) instead of going quiet, and never fabricate a pending reviewer's result. A standard review typically takes 15-25 minutes. A team review typically takes 45 minutes or more.

## Step 5: Present results

When the reviewer's completion notification arrives (standard mode) or you finish consolidation (team mode):

1. **Check that a report came back** (standard mode; in team mode the manual's Step 6 covers each reviewer). Do not present a result that is not a report: a harness note that the reviewer stopped early or delivered nothing, a request the API declined, or text that is empty or cut off. Two results are not failures and get no retry. A reviewer stopped on purpose (the user stopped it, or its result says a tool that stops agents did) is reported to the user as not completed. A reviewer that says its scope was empty is passed on to the user together with the scope it was given. Any other result that is not a report gets one retry: continue the agent when the harness note says how, otherwise dispatch the reviewer once more with the same prompt, choosing the model as for every dispatch. If the retry also returns no report and a safeguard declined the request (an API refusal, not the reviewer disagreeing with the task), tell the user the review was declined, on which attempts and models, and do not run it yourself. After any other failed retry, run the review inline as "Dispatch or inline" describes and tell the user which path produced the report.

2. **Take the report from the reviewer's final message** — or from the file it names, if the report was oversized. Spot-check before presenting: the header's `Dimension refs read:` line is present (or carries the reviewer's explicit unavailable note), and 2-3 file:line citations match the actual code. If a citation doesn't hold up, say so next to that finding rather than silently presenting it.

3. Display the report verbatim. Do not summarize, condense, or reformat.

4. After the report, prompt:

   ```
   Apply any of these findings? Tell me which:
   - "all [R] and [R?]" / "all P0 and P1"
   - "finding 3 and 7"
   - "everything in <filename>"
   - "skip" if you want to handle it yourself
   ```

5. **Do NOT auto-apply findings.** The user explicitly chooses.

6. If the user asks to apply specific findings, **you (the orchestrator) make the edits using Edit/Write**. Do not re-dispatch the reviewer agent for fixes — it's a reviewer, not an implementer. Apply each requested finding's "Suggested fix" to the indicated file:line. Be careful with `.plist`, `.entitlements`, `.xcprivacy` files — these are XML and need precise edits (and keep `.xcprivacy` free of XML comments).

7. After applying any fixes, offer:
   - Re-run the review on the same scope to verify nothing regressed
   - Run `swiftlint` to confirm style fixes are clean
   - Run `xcodebuild build` to confirm the project still compiles

## Notes

- If the user has a local iOS knowledge base or notes directory, pass its path in the prompt; the reviewer reads it alongside the canonical Apple sources. Without one, the review works entirely from canonical sources.
- The two verdicts answer different questions and are never merged: submission follows rejection risk, engineering follows the worst behavior defect whatever dimension it is filed under. An app can be `READY` and `NEEDS WORK`.
- Standard mode is usually sufficient for codebases under ~80 Swift files. Team mode adds the seam review and a dedicated runtime pass at two to three times the wall clock.

## When to skip parts of the workflow

- **No git repo**: skip diff-based scopes; default to single-file or directory mode.
- **No Xcode project / Package.swift**: tell the user; dispatch the agent anyway with file-level scope. Findings will be SOURCE-only.
- **No swiftlint / periphery installed**: skip those steps; tell the agent in the prompt that they're unavailable.
- **No simulator** (CI, sandboxed, or first-launch-locked Xcode): tell the agent; RUNTIME checks stay `[R?]` with the gap named. Never let it skip silently.
- **No App Store Connect access**: tell the agent; submission verdict will be limited to SOURCE-derivable findings. The agent will not assert `[R]` for ASC-only findings.
