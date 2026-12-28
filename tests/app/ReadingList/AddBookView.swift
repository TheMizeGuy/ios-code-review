import SwiftUI

struct AddBookView: View {
    @State var isbn: String

    @Environment(Library.self) private var library
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var author = ""
    @State private var pageCount = ""
    @State private var message: LocalizedStringKey?

    private let catalogue = Catalogue()

    var body: some View {
        Form {
            Section {
                TextField("ISBN", text: $isbn)
                    .keyboardType(.numbersAndPunctuation)
                    .autocorrectionDisabled()
                Button("Look it up") { Task { await lookUp() } }
                    .disabled(isbn.isEmpty)
            } footer: {
                if let message { Text(message) }
            }
            Section {
                TextField("Title", text: $title)
                TextField("Author", text: $author)
                TextField("Pages", text: $pageCount)
                    .keyboardType(.numberPad)
            }
        }
        .navigationTitle("Add a book")
        .toolbar {
            Button("Save", action: save).disabled(title.isEmpty || (Int(pageCount) ?? 0) < 1)
        }
        .task {
            if !isbn.isEmpty && title.isEmpty { await lookUp() }
        }
    }

    private func lookUp() async {
        do {
            guard let book = try await catalogue.book(isbn: isbn) else {
                message = "The catalogue does not know this number."
                return
            }
            title = book.title
            author = book.author
            pageCount = String(book.pageCount)
            message = nil
        } catch {
            message = "The catalogue did not answer. You can fill in the book by hand."
        }
    }

    private func save() {
        guard let pageCount = Int(pageCount) else { return }
        library.save(Book(id: UUID(), title: title, author: author, isbn: isbn.isEmpty ? nil : isbn, pageCount: pageCount))
        dismiss()
    }
}
