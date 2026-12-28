import Foundation
import Observation
import WidgetKit

/// The books and notes on this phone, in one JSON file.
@MainActor @Observable
final class Library {
    private struct Stored: Codable {
        var snapshot = Snapshot()
        /// Books and notes the server does not have yet.
        var unsent: Set<UUID> = []
    }

    private(set) var saveFailed = false
    /// The file could not be read when the app started, and this is an empty library in its place.
    let startedEmpty: Bool
    /// Counts what the person changed on this phone.
    private(set) var changes = 0
    private var stored: Stored
    private let file: URL

    init(file: URL = .applicationSupportDirectory.appending(path: "library.json")) {
        self.file = file
        do {
            stored = try Self.load(from: file)
            startedEmpty = false
        } catch {
            // The next save would write over the file, so it is put aside.
            try? FileManager.default.moveItem(at: file, to: file.appendingPathExtension("damaged-\(UUID())"))
            stored = Stored()
            startedEmpty = true
        }
    }

    var snapshot: Snapshot { stored.snapshot }
    var books: [Book] { stored.snapshot.books }
    var unsentBooks: [Book] { books.filter { stored.unsent.contains($0.id) } }
    var unsentNotes: [Note] { stored.snapshot.notes.filter { stored.unsent.contains($0.id) } }

    func book(_ id: Book.ID) -> Book? { books.first { $0.id == id } }
    func note(_ id: Note.ID) -> Note? { stored.snapshot.notes.first { $0.id == id } }
    func notes(of book: Book) -> [Note] { stored.snapshot.notes.filter { $0.bookID == book.id }.sorted { $0.page < $1.page } }

    func save(_ book: Book) {
        change(book)
        write()
        showInWidget()
    }

    func save(_ note: Note) {
        change(note)
        write()
    }

    /// Books and notes go back to what they are in the snapshot. Newer ones stay.
    func restore(_ snapshot: Snapshot) {
        snapshot.books.forEach(change)
        snapshot.notes.forEach(change)
        write()
        showInWidget()
    }

    func markSent(_ sent: Book) {
        guard book(sent.id) == sent else { return }
        stored.unsent.remove(sent.id)
        write()
    }

    func markSent(_ sent: Note) {
        guard note(sent.id) == sent else { return }
        stored.unsent.remove(sent.id)
        write()
    }

    /// For an account that may not have any of it yet.
    func markAllUnsent() {
        stored.unsent = Set(books.map(\.id) + stored.snapshot.notes.map(\.id))
        write()
    }

    /// Takes over what other devices wrote. The later change wins, here and on the server.
    func merge(_ remote: Snapshot) {
        for book in remote.books where book.changedAt > (self.book(book.id)?.changedAt ?? .distantPast) {
            put(book, into: &stored.snapshot.books)
        }
        for note in remote.notes where note.changedAt > (self.note(note.id)?.changedAt ?? .distantPast) {
            put(note, into: &stored.snapshot.notes)
        }
        write()
        showInWidget()
    }

    private func change(_ book: Book) {
        var book = book
        book.changedAt = .now
        put(book, into: &stored.snapshot.books)
        stored.unsent.insert(book.id)
        changes += 1
    }

    private func change(_ note: Note) {
        var note = note
        note.changedAt = .now
        put(note, into: &stored.snapshot.notes)
        stored.unsent.insert(note.id)
        changes += 1
    }

    private func put<Item: Identifiable>(_ item: Item, into items: inout [Item]) {
        if let index = items.firstIndex(where: { $0.id == item.id }) {
            items[index] = item
        } else {
            items.append(item)
        }
    }

    private func showInWidget() {
        let open = books.filter { $0.readAt != nil && !$0.isFinished }
        let latest = open.max { ($0.readAt ?? .distantPast) < ($1.readAt ?? .distantPast) }
        ReadingNow.write(latest.map { ReadingNow(title: $0.title, percent: $0.percentRead) })
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func write() {
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(stored).write(to: file, options: .atomic)
            saveFailed = false
        } catch {
            saveFailed = true
        }
    }

    private static func load(from file: URL) throws -> Stored {
        guard FileManager.default.fileExists(atPath: file.path(percentEncoded: false)) else { return Stored() }
        return try JSONDecoder().decode(Stored.self, from: Data(contentsOf: file))
    }
}
