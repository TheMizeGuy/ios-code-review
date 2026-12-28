import Foundation
import Testing
@testable import ReadingList

struct BackupsTests {
    private let backups = Backups(folder: .temporaryDirectory.appending(path: UUID().uuidString))

    @Test func listsTheOldestFirst() throws {
        for day in ["2026-03-02", "2026-03-01", "2026-03-03"] { try add(day) }
        #expect(backups.all().map { $0.url.lastPathComponent } == ["2026-03-01.json", "2026-03-02.json", "2026-03-03.json"])
    }

    @Test func keepsOneBackupADay() throws {
        try add("2026-03-01")
        try add("2026-03-01")
        #expect(backups.all().count == 1)
    }

    private func add(_ day: String) throws {
        try backups.add(Snapshot(), on: Date.ISO8601FormatStyle(timeZone: .current).year().month().day().parse(day))
    }
}
