import Foundation
import Observation

enum Route: Hashable {
    case book(Book.ID)
    case note(Note.ID)
    case newNote(Note)
    case add(isbn: String)
    case catalogue
    case settings
    case privacy
}

@MainActor @Observable
final class Router {
    var path: [Route] = []

    /// readinglist://add?isbn=9780141439518
    func open(_ url: URL) {
        guard url.scheme == "readinglist" else { return }
        switch url.host() {
        case "add":
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
            path = [.add(isbn: items?.first { $0.name == "isbn" }?.value ?? "")]
        default:
            break
        }
    }
}
