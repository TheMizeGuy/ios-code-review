import Foundation
import Testing
@testable import ReadingList

@MainActor
struct RouterTests {
    private let router = Router()

    @Test func opensTheFormForABook() {
        router.open(URL(string: "readinglist://add?isbn=9780141439518")!)
        #expect(router.path == [.add(isbn: "9780141439518")])
    }

    @Test func ignoresOtherLinks() {
        router.open(URL(string: "https://readinglist.example/add")!)
        router.open(URL(string: "readinglist://unknown")!)
        #expect(router.path.isEmpty)
    }
}
