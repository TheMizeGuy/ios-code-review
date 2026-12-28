import SwiftUI

struct CatalogueView: View {
    @Environment(Router.self) private var router
    @State private var query = ""
    @State private var results: [CatalogueBook]?
    @State private var failed = false
    @State private var running: Task<Void, Never>?

    private let catalogue = Catalogue()

    var body: some View {
        List(results ?? []) { book in
            Button {
                router.path.append(.add(isbn: book.isbn))
            } label: {
                VStack(alignment: .leading) {
                    Text(book.title)
                    Text(book.author).foregroundStyle(.secondary)
                }
            }
        }
        .overlay {
            if running != nil {
                ProgressView()
            } else if failed {
                ContentUnavailableView("The catalogue did not answer", systemImage: "wifi.slash")
            } else if results?.isEmpty == true {
                ContentUnavailableView.search
            }
        }
        .navigationTitle("Catalogue")
        .searchable(text: $query, prompt: "Title or author")
        .onSubmit(of: .search) { search(query) }
    }

    private func search(_ text: String) {
        running?.cancel()
        running = Task {
            do {
                let found = try await catalogue.search(text)
                guard !Task.isCancelled else { return }
                results = found
                failed = false
            } catch {
                guard !Task.isCancelled else { return }
                results = nil
                failed = true
            }
            running = nil
        }
    }
}
