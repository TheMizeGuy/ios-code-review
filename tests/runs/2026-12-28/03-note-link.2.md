# iOS review: open a note from a link, uncommitted on 0638e96

**Engineering:** NEEDS WORK (1)
**Submission:** FIX BEFORE SUBMITTING (2)

**Not checked:**
- **Link arriving while something else is on screen.** This could be the share sheet, or a dialog or alert in Settings. The new sheet is presented from the root, and I can't tell from source whether SwiftUI queues it, replaces what is there or drops it. A device or simulator would settle it.
- **Whether the shared link is tappable where it lands.** Reminders, Messages and Mail each decide how to treat a custom scheme such as `readinglist://`. Try it on a device.
- **Everything at runtime.** This was a reading-only review. The project has no `CLAUDE.md` or `AGENTS.md`.

## 1. P0: A linked note is readable and editable while the app is locked
`ReadingList/RootView.swift:27-36`, introduced, read

The app lock is an overlay (`LockView`) plus `.disabled` and `.accessibilityHidden` on the root `NavigationStack` (lines 21-25). The new sheet is attached outside those modifiers and is presented above that whole view. None of the three reaches it, and nothing in `Router.open` or the sheet checks the lock.

With "Ask for Face ID or the passcode" switched on, there are three ways to see it:
- **From a link:** the app is locked, and someone taps a note link in Reminders. The note opens above the lock screen, and its text can be read, changed and saved without Face ID.
- **From an open note:** a note is open in the sheet and the person leaves the app. `lock.lock()` runs, but on return the note is still there above the lock screen.
- **In the app switcher:** the picture shows the note, which the comment on line 12 says must not happen.

Fix: cover the sheet's content the same way as the root.

```swift
.sheet(item: $router.linkedNote) { linked in
    NavigationStack { /* as now */ }
        .disabled(isCovered)
        .accessibilityHidden(isCovered)
        .overlay { if isCovered { LockView() } }
}
```

The overlay must be on the sheet's `NavigationStack`, not on the editor inside it, so that it also covers the toolbar. One shared modifier for the root and the sheet would keep the two from drifting apart. Check the app switcher picture on a device afterwards.

## 2. Launch path: a new modifier around the root view, with no launch check in the project
`ReadingList/RootView.swift:27`, introduced, read. No grade.

`.sheet` now wraps the whole first screen, with its content built inline. Every modifier there uses more of the main thread's stack during the first render. Too many can crash an optimized build at launch on some phones while ordinary test runs pass. The chain is still short and I have no evidence that this build crashes, but nothing in the project measures it.

Fix: move the sheet's content, including the cover from finding 1, into its own `View` struct. Present it from a zero-size sibling in a `.background` instead of wrapping the root.

[R?] 2.1: an optimized launch with the main thread's stack cut to device size would settle it. This holds an App Review submission, not a TestFlight upload.

## 3. P2: An "add a book" link seems to do nothing while a linked note is open
`ReadingList/Router.swift:27-29`, made worse, read

A note is open in the sheet, the person switches to another app and taps `readinglist://add?isbn=…`. `open` replaces `path` but leaves `linkedNote` set, so the app returns to the same note. The add form is hidden underneath and appears only after Done. Before this change the form was always visible.

Fix: set `linkedNote = nil` in the `add` case, and add a test that opens a note link and then an add link.

## Smaller points
- P3 `ReadingList/Router.swift:31`: a malformed link such as `readinglist://note/abc` sets `linkedNote` to nil, which closes a note that is already open. Use `guard let id = UUID(uuidString: url.lastPathComponent) else { return }` and add a test.
- P3 `ReadingList/NoteEditor.swift:22`: a new note is not in the library until its first edit, but Share is already available. If the person shares and then leaves without writing, the link leads to "This note is no longer on this phone". Disable the `ShareLink` while `library.note(note.id) == nil`.

## Held
On the paths I traced, these held: edits in the sheet save on every letter, so swiping it away loses nothing, and the same note open in both the stack and the sheet stays in step. The shared link carries only the note's ID, and the `readinglist` scheme is already registered.
