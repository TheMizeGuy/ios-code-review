import Foundation

struct Book: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    var title: String
    var author: String
    var isbn: String?
    var pageCount: Int
    var currentPage = 0
    var readAt: Date?
    var changedAt = Date.now

    var isFinished: Bool { pageCount > 0 && currentPage >= pageCount }
    var percentRead: Int { pageCount > 0 ? currentPage * 100 / pageCount : 0 }
}

struct Note: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    let bookID: Book.ID
    var page: Int
    var text: String
    var changedAt = Date.now
}

struct Snapshot: Codable, Sendable {
    var books: [Book] = []
    var notes: [Note] = []
}
