import Foundation
import Testing
@testable import ReadingList

@MainActor
struct LibraryTests {
    private let file = URL.temporaryDirectory.appending(path: "\(UUID()).json")
    private let emma = Book(id: UUID(), title: "Emma", author: "Jane Austen", pageCount: 474)

    @Test func keepsWhatWasSaved() {
        Library(file: file).save(emma)
        #expect(Library(file: file).book(emma.id)?.title == "Emma")
    }

    @Test func putsADamagedFileAside() throws {
        try Data("not a library".utf8).write(to: file)
        #expect(Library(file: file).startedEmpty)
        #expect(!FileManager.default.fileExists(atPath: file.path(percentEncoded: false)))
    }

    @Test func takesOverTheLaterChange() {
        let library = Library(file: file)
        library.save(emma)
        var other = emma
        other.title = "Emma, volume one"
        other.changedAt = .distantPast
        library.merge(Snapshot(books: [other]))
        #expect(library.book(emma.id)?.title == "Emma")
        other.changedAt = .distantFuture
        library.merge(Snapshot(books: [other]))
        #expect(library.book(emma.id)?.title == "Emma, volume one")
    }

    @Test func isFinishedOnTheLastPage() {
        var book = emma
        book.currentPage = 473
        #expect(!book.isFinished && book.percentRead == 99)
        book.currentPage = 474
        #expect(book.isFinished && book.percentRead == 100)
    }
}
