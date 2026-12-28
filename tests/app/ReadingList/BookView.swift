import SwiftUI

struct BookView: View {
    let id: Book.ID

    @Environment(Library.self) private var library

    var body: some View {
        if let book = library.book(id) {
            List {
                Section {
                    LabeledContent("Author", value: book.author)
                    Stepper("Page \(book.currentPage) of \(book.pageCount)", value: page(of: book), in: 0...book.pageCount)
                    ProgressView(value: Double(book.percentRead), total: 100)
                        .accessibilityLabel("Read so far")
                }
                Section("Notes") {
                    ForEach(library.notes(of: book)) { NoteRow(note: $0) }
                    NavigationLink("Add a note", value: Route.newNote(Note(id: UUID(), bookID: book.id, page: book.currentPage, text: "")))
                }
            }
            .navigationTitle(book.title)
        } else {
            Missing(title: "This book is no longer on this phone")
        }
    }

    private func page(of book: Book) -> Binding<Int> {
        Binding {
            book.currentPage
        } set: { page in
            var changed = book
            changed.currentPage = page
            if page > book.currentPage {
                changed.readAt = .now
                Streak().read()
            }
            library.save(changed)
        }
    }
}

private struct NoteRow: View {
    let note: Note

    var body: some View {
        NavigationLink(value: Route.note(note.id)) {
            VStack(alignment: .leading) {
                Text(note.text).lineLimit(2)
                Text("Page \(note.page)").font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}
