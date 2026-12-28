import Foundation

/// The server of the account. It has one library for each account and keeps the later version of every book and note.
struct API: Sendable {
    struct Failure: Error { let status: Int }

    var base = URL(string: "https://api.readinglist.example/v1")!

    /// Keeps no answers on disk, because they hold notes.
    private static let session = URLSession(configuration: .ephemeral)

    func signIn(email: String, password: String) async throws -> String {
        struct Answer: Decodable { let token: String }
        let body = try JSONEncoder().encode(["email": email, "password": password])
        return try JSONDecoder().decode(Answer.self, from: try await send("POST", "session", body: body)).token
    }

    func library(token: String) async throws -> Snapshot {
        try JSONDecoder().decode(Snapshot.self, from: try await send("GET", "library", token: token))
    }

    func put(_ book: Book, token: String) async throws {
        _ = try await send("PUT", "books/\(book.id)", token: token, body: try JSONEncoder().encode(book))
    }

    func put(_ note: Note, token: String) async throws {
        _ = try await send("PUT", "notes/\(note.id)", token: token, body: try JSONEncoder().encode(note))
    }

    func deleteAccount(token: String) async throws {
        _ = try await send("DELETE", "account", token: token)
    }

    private func send(_ method: String, _ path: String, token: String? = nil, body: Data? = nil) async throws -> Data {
        var request = URLRequest(url: base.appending(path: path))
        request.httpMethod = method
        request.httpBody = body
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        let (data, response) = try await Self.session.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else { throw Failure(status: status) }
        return data
    }
}
