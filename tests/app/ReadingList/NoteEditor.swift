import SwiftUI

/// Works on the library itself: every letter is saved, and what another device wrote shows at once.
struct NoteEditor: View {
    /// A new note is not in the library before its first letter.
    let note: Note

    @Environment(Library.self) private var library

    private var current: Note { library.note(note.id) ?? note }

    var body: some View {
        Form {
            Stepper("Page \(current.page)", value: binding(\.page), in: 0...9_999)
            TextEditor(text: binding(\.text))
                .frame(minHeight: 240)
                .accessibilityLabel("Note")
        }
        .navigationTitle("Note")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func binding<Value: Equatable & Sendable>(_ part: WritableKeyPath<Note, Value> & Sendable) -> Binding<Value> {
        Binding {
            current[keyPath: part]
        } set: { value in
            guard value != current[keyPath: part] else { return }
            var changed = current
            changed[keyPath: part] = value
            library.save(changed)
        }
    }
}
