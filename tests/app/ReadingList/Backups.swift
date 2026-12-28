import Foundation

struct Backup: Identifiable, Hashable, Sendable {
    let url: URL
    let day: Date
    var id: URL { url }
}

/// One file a day with the whole library.
struct Backups: Sendable {
    var folder = URL.applicationSupportDirectory.appending(path: "backups", directoryHint: .isDirectory)

    private static let name = Date.ISO8601FormatStyle(timeZone: .current).year().month().day()

    /// Oldest first.
    func all() -> [Backup] {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return files
            .compactMap { url in
                (try? Self.name.parse(url.deletingPathExtension().lastPathComponent)).map { Backup(url: url, day: $0) }
            }
            .sorted { $0.day < $1.day }
    }

    func add(_ snapshot: Snapshot, on day: Date = .now) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appending(path: day.formatted(Self.name) + ".json")
        try JSONEncoder().encode(snapshot).write(to: file, options: .atomic)
    }

    func read(_ backup: Backup) throws -> Snapshot {
        try JSONDecoder().decode(Snapshot.self, from: Data(contentsOf: backup.url))
    }

    func delete(_ backup: Backup) throws {
        try FileManager.default.removeItem(at: backup.url)
    }
}
