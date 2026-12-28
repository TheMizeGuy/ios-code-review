# iOS review: uncommitted "open a note from a link" change, on top of a1f9107

Engineering: **NEEDS WORK** (1)
Submission: **FIX BEFORE SUBMITTING** (1, 4)

Not checked:
- **Nothing was run.** All findings come from reading the source.
- **A link that arrives while another dialog is open.** This could be the restore or delete confirmation in Settings, or the share sheet. Whether the note then appears, waits or is dropped needs a device.
- **Whether other apps make `readinglist://` tappable.** Some may show a shared custom-scheme address as plain text. Try Reminders and Messages, since the feature depends on it.
- **Toolchain and App Store Connect state.** The SDK used for the upload and the App Store Connect entries are not visible in the source.

## 1. P0: The linked note appears above the app lock, readable and editable
`ReadingList/RootView.swift:27-36`, introduced, read

The app lock consists of `.disabled`, `.accessibilityHidden` and a `LockView` overlay on the root `NavigationStack` (lines 21-25). A sheet is presented above that whole view, and this one is attached outside `.disabled`. None of the three reaches it, and neither `Router.open` nor the sheet checks the lock.

There are three ways to reach it with "Ask for Face ID or the passcode" switched on:
- **Without a link:** the owner opens a note from a reminder and leaves the app with the sheet open. `lock.lock()` runs in the background. Whoever opens the app next sees the note, with the lock screen hidden behind it. They can read it, edit it, and every edit is saved and synced.
- **With a link:** the app is locked or not running, and someone taps a note link in Reminders. The note opens with no Face ID prompt.
- **App switcher:** its picture shows the note, although the comment at line 12 says the library is covered there.

Fix: put the same cover on the sheet's content. The outer cover stays for the library.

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
// on the root NavigationStack, and on the NavigationStack inside the sheet:
.modifier(Covered(isCovered: isCovered))
```

Apply it to the sheet's `NavigationStack`, not to `NoteEditor`, so that Done and Share are covered too. Don't solve it by checking the lock only in `Router.open`: that leaves the first case and the app switcher open.

[R?] 1.6 (Data Security): the source shows the bypass, but whether App Review notices or objects is uncertain. To confirm it on a device, turn the lock on, open a note link, leave the app and return.

## 2. P2: An "add a book" link seems to do nothing while a linked note is open
`ReadingList/Router.swift:27-29`, introduced, read

With the note sheet open, `readinglist://add?isbn=…` replaces `path` but leaves `linkedNote` set. The add form opens underneath the sheet, so the person still sees the note. After Done they land on a form they did not expect, and the place they had before is gone.

Fix: set `linkedNote = nil` in the `add` case. Edits to the note are already saved with each letter.

## 3. P2: An empty new note can share a link that leads nowhere
`ReadingList/NoteEditor.swift:21-23`, introduced, read

"Add a note" opens this editor with a note that is not in the library until its first change (see the comment at line 5). Share is available straight away. If the person shares the link and leaves without typing, the link opens "This note is no longer on this phone", though the note never existed.

Fix: add `.disabled(library.note(note.id) == nil)` to the `ShareLink`.

## 4. No grade: The change adds a presentation modifier around the first screen's root
`ReadingList/RootView.swift:27`, introduced, read

SwiftUI can run out of main-thread stack while building the first screen, which crashes some phones at launch while ordinary test runs pass. Each modifier around the root adds to that. This chain is short, so I see no sign of an actual crash, but the project has no check that measures it.

Fix: attach the sheet to a zero-size sibling, such as a `Color.clear` in the root's `.background`, inside its own `ViewModifier`. The cover from finding 1 is still needed on the sheet's content.

[R?] 2.1(a): settled by launching an optimized build with the main thread's stack cut to device size. This holds an App Review submission, not a TestFlight upload.

## Smaller points
- P3 `ReadingList/Router.swift:31`: a malformed link such as `readinglist://note/abc` sets `linkedNote` to nil, which closes a note that is already open. Use `guard let id = UUID(uuidString: url.lastPathComponent) else { return }`.
- P3 `ReadingListTests/RouterTests.swift:14-20`: the new test covers only a valid link. Add a malformed link and an `add` link, each arriving while a note is open.

## Held
On the paths I traced, these held: the shared URL matches what the router parses, a second note link replaces the first, and editing one note in both the stack and the sheet uses the same library data.
