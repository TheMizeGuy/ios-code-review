# iOS review: note links (`readinglist://note/<id>`), uncommitted change on ee8df49

Engineering: **NEEDS WORK** (1)
Submission: **FIX BEFORE SUBMITTING** (2)

Not checked:
- **Link arriving during another presentation:** I can't tell from the source whether the sheet appears while a Settings dialog, an alert or the share sheet is open. A device or simulator run would settle it.
- **Sharing to other apps:** Reminders and other share targets may not accept a `readinglist://` URL or make it tappable. A device would settle it.
- **Build and tests:** nothing was built or run, as the brief asked.

The project has no `CLAUDE.md` or `AGENTS.md`, so I used the default rules.

## 1. P0: the linked note is shown and editable while the app is locked
`ReadingList/RootView.swift:27-36`, introduced, read

The app lock is an overlay plus `.disabled` and `.accessibilityHidden` on the root `NavigationStack` (lines 21-25). The new sheet is attached outside those modifiers and is presented above the overlay, so none of them reach it. `Router.open` doesn't check the lock either.

There are two ways in, both with "Ask for Face ID or the passcode" turned on:
- **Through a link:** the app is locked or not running. Someone holding the unlocked phone taps a note link in Reminders. The note slides up over "Your reading list is locked", and they can read, edit and share it without Face ID. Edits are saved at every letter and sync to the owner's other devices.
- **Through a sheet left open:** the owner opens a note from a link and leaves the app. The app switcher picture shows the note, although `isCovered` exists to prevent that. `lock.lock()` runs in the background, but on return the note is still open and editable above the lock screen. It stays that way until someone closes the sheet.

Fix: give the sheet's content the same cover as the root. Checking the lock only in `Router.open` would leave the second case open. One shared modifier keeps the two in step:

```swift
private struct Covered: ViewModifier {
    let isCovered: Bool
    func body(content: Content) -> some View {
        content
            .disabled(isCovered)
            .accessibilityHidden(isCovered)
            .overlay { if isCovered { LockView() } }
    }
}
```

Apply it to the root `NavigationStack` and to the `NavigationStack` inside the sheet. It must go outside the sheet's stack so that it also covers the toolbar with the share button.

## 2. No grade: a new modifier on the launch path, with no check that measures it
`ReadingList/RootView.swift:27-36`, introduced, read

The change wraps the app's root view in one more presentation modifier, `.sheet`, with its content inline. Added structure at the root uses main-thread stack during the first render, and too much of it crashes the app at launch on some phones while normal test runs pass. This chain is short and I saw no sign that it is near the limit, but the project has no test or CI step that measures it.

Fix: move the sheet's content into its own `View` struct. Attach `.sheet` to a zero-size sibling, such as a `Color.clear` in `.background`, instead of wrapping the root.

[R?] 2.1: an optimized build launched with the main thread's stack cut to device size would settle it. This holds an App Review submission, not a TestFlight upload.

## 3. P2: an "add book" link does nothing visible while a linked note is open
`ReadingList/Router.swift:27-29`, introduced, read

The user opens a note from a link, leaves the sheet up, then taps `readinglist://add?isbn=…` in another app. The `add` case replaces `path` but leaves `linkedNote` set. The form opens behind the sheet, so the user still sees the note and the link seems broken. After they tap Done, they land on an add form instead of the screen they had left.

Fix: set `linkedNote = nil` in the `add` case, and add a router test that opens a note link and then an add link.

## 4. P2: a new, empty note can be shared as a link that leads nowhere
`ReadingList/NoteEditor.swift:21-23`, introduced, read

"Add a note" opens the editor with a note that is not in the library until its first change (see the comment on line 5). The share button is already active then. If the user shares the link to Reminders first and goes back without typing, the ID is never saved. The reminder later opens "This note is no longer on this phone", and the ID can't be recovered.

Fix: add `.disabled(library.note(note.id) == nil)` to the `ShareLink`. It becomes active with the first change.

## Smaller points
- P3 `ReadingList/Router.swift:31`: a malformed link such as `readinglist://note/abc` sets `linkedNote` to nil, which closes a note that is already open. Use `guard let id = UUID(uuidString: url.lastPathComponent) else { return }` before assigning.
- P3 `ReadingListTests/RouterTests.swift:22-26`: `ignoresOtherLinks` never checks `linkedNote`. Add an expectation that it stays nil, and a case for the malformed link.

## Held
Held on the paths I traced: the sheet gets the library and lock from the environment, and a missing note shows a message with a working Done button. Text is saved at every letter, so closing or replacing the sheet loses nothing, and a note link leaves the navigation path untouched.
