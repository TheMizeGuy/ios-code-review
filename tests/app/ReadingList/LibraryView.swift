import SwiftUI

struct LibraryView: View {
    @Environment(Library.self) private var library

    private let streak = Streak()

    var body: some View {
        List {
            if streak.days() > 1 {
                Text("\(streak.days()) days in a row").font(.headline)
            }
            section("Reading", books: library.books.filter { !$0.isFinished })
            section("Finished", books: library.books.filter(\.isFinished))
        }
        .overlay {
            if library.books.isEmpty {
                ContentUnavailableView("No books yet", systemImage: "books.vertical", description: library.startedEmpty
                    ? Text("Your library could not be read. Go back to a backup in Settings.")
                    : Text("Add the one you are reading."))
            }
        }
        .safeAreaInset(edge: .bottom) {
            if library.saveFailed {
                Label("Your last change could not be saved", systemImage: "exclamationmark.triangle")
                    .padding()
                    .background(.regularMaterial, in: .capsule)
            }
        }
        .navigationTitle("Reading list")
        .toolbar {
            NavigationLink(value: Route.settings) { Label("Settings", systemImage: "gearshape") }
            NavigationLink(value: Route.catalogue) { Label("Search the catalogue", systemImage: "magnifyingglass") }
            NavigationLink(value: Route.add(isbn: "")) { Label("Add a book", systemImage: "plus") }
        }
    }

    @ViewBuilder
    private func section(_ title: LocalizedStringKey, books: [Book]) -> some View {
        if !books.isEmpty {
            Section(title) {
                ForEach(books) { BookRow(book: $0) }
            }
        }
    }
}

struct BookRow: View {
    let book: Book

    var body: some View {
        NavigationLink(value: Route.book(book.id)) {
            LabeledContent {
                Text(book.percentRead, format: .percent)
            } label: {
                Text(book.title)
                Text(book.author)
            }
        }
    }
}
