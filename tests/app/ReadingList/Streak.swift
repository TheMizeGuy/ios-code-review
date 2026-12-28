import Foundation

/// How many days in a row something was read.
struct Streak {
    var defaults = UserDefaults.standard
    var calendar = Calendar.current

    private var lastDay: Date? { defaults.object(forKey: "streakLastDay") as? Date }

    func days(on date: Date = .now) -> Int {
        guard let lastDay, let gap = daysBetween(lastDay, date), gap <= 1 else { return 0 }
        return defaults.integer(forKey: "streakDays")
    }

    func read(on date: Date = .now) {
        if let lastDay, daysBetween(lastDay, date) == 0 { return }
        defaults.set(days(on: date) + 1, forKey: "streakDays")
        defaults.set(date, forKey: "streakLastDay")
    }

    private func daysBetween(_ start: Date, _ end: Date) -> Int? {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: start), to: calendar.startOfDay(for: end)).day
    }
}
