import BackgroundTasks
import Foundation

/// The work of the night: a backup, then a sync.
@MainActor
enum Nightly {
    static nonisolated let id = "com.example.readinglist.nightly"
    static let backupsKept = 14

    static func schedule() {
        let request = BGAppRefreshTaskRequest(identifier: id)
        request.earliestBeginDate = Calendar.current.nextDate(after: .now, matching: DateComponents(hour: 3), matchingPolicy: .nextTime)
        try? BGTaskScheduler.shared.submit(request)
    }

    static func run(_ model: AppModel) async {
        schedule()
        if (try? model.backups.add(model.library.snapshot)) != nil {
            for backup in model.backups.all().dropLast(backupsKept) { try? model.backups.delete(backup) }
        }
        await model.sync.run()
    }
}
