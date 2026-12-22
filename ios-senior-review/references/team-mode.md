# Team review

For the session that leads a review too large for one reviewer. You split the code, send the reviewers in one message, read the seams between their parts yourself and write one report.

The scope is what the user asked for: the whole app, a folder, or everything since a release. Below about 30 Swift files one reviewer is enough; say so and send that one. Otherwise use 4 to 10. When ten cannot read the scope with care, agree on a narrower one with the user instead of spreading them thinner.

## Split the code

- One part is everything Apple reads beside the app: every `Info.plist`, entitlements file, privacy manifest, build setting, scheme and package manifest, and the privacy policy text together with the code that sends data off the device. The last two belong together because a reviewer who sees only one of them cannot notice that they disagree.
- One part for each extension or companion target, the smallest ones combined. Count targets from the `productType = "com.apple.product-type` lines in `project.pbxproj`, because names mislead.
- The rest of the app by feature. Every file is in exactly one part, with its tests. Leave out vendored and generated code.

While you split, list the seams: the types, singletons, delegates and constants that one part defines and another uses. The app root is always one, with every modifier, overlay and `View` extension that other parts apply to it.

Show the user the parts and the seams and start. They already asked for this review, so it needs no answer.

## Send the reviewers

Send all of them in one message. Each is an `ios-code-review:senior-ios-reviewer` with the skill's brief and these lines:

```
Part: <name, its files, and what to look at hardest>
Other parts: <one line each>
Outside your part: do not review it. When your part depends on another, name both files and the question in one line.
```

Reviewers never build, because several builds of one project collide. When the machine may build, run `xcodebuild analyze` and `periphery scan` once yourself first and give every reviewer the output under `Proven`.

If a rate limit or a session reset stops them, send the rest in smaller groups. A part whose reviewer returns nothing gets one more try; after that, read it yourself. A part that a safeguard declined twice is reviewed by nobody: say so in the report.

## Read the seams

This is yours, because no reviewer saw both sides. For each seam, and for each question a reviewer raised about another part, read both sides together and look for:

- a check the receiver assumes and the sender never makes;
- a way around a guard: find every caller of the sign-in, content filter and payment entry points;
- work that changes thread or owner at the boundary;
- two halves that are each right and wrong together.

Every question ends as a finding, as answered, or as open with what would settle it.

## Write one report

Use the shape and the verdict rules of `${CLAUDE_PLUGIN_ROOT}/agents/senior-ios-reviewer.md`, for the whole scope. Confirm each P0 and P1 in the code. Merge findings that have the same cause, list a pattern that repeats across files once with its places, and settle a disputed grade from the code. Say which part or seam each finding came from, and which parts nobody reviewed.

When a machine may run a simulator, one more reviewer can try to reproduce the open questions after everyone else is done, with `${CLAUDE_PLUGIN_ROOT}/references/runtime-pass.md`.
