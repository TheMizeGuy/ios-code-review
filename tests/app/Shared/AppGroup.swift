import Foundation

enum AppGroup {
    static let id = "group.com.example.readinglist"

    static var folder: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: id)
    }
}

/// What the widget shows. The app writes it, the widget reads it.
struct ReadingNow: Codable {
    var title: String
    var percent: Int

    private static var file: URL? { AppGroup.folder?.appending(path: "now.json") }

    static func read() -> ReadingNow? {
        guard let file, let data = try? Data(contentsOf: file) else { return nil }
        return try? JSONDecoder().decode(ReadingNow.self, from: data)
    }

    static func write(_ now: ReadingNow?) {
        guard let file else { return }
        if let now, let data = try? JSONEncoder().encode(now) {
            try? data.write(to: file, options: .atomic)
        } else {
            try? FileManager.default.removeItem(at: file)
        }
    }
}
