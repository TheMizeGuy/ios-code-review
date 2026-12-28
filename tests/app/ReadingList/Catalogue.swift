import Foundation

struct CatalogueBook: Decodable, Identifiable, Hashable, Sendable {
    let isbn: String
    let title: String
    let author: String
    let pageCount: Int
    var id: String { isbn }
}

/// The public catalogue of books. It needs no account.
struct Catalogue: Sendable {
    var base = URL(string: "https://catalogue.readinglist.example/v1/books")!

    func search(_ text: String) async throws -> [CatalogueBook] {
        try await load(URLQueryItem(name: "q", value: text))
    }

    func book(isbn: String) async throws -> CatalogueBook? {
        try await load(URLQueryItem(name: "isbn", value: isbn)).first
    }

    private func load(_ item: URLQueryItem) async throws -> [CatalogueBook] {
        let (data, response) = try await URLSession.shared.data(from: base.appending(queryItems: [item]))
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode([CatalogueBook].self, from: data)
    }
}
