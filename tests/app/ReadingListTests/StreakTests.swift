import Foundation
import Testing
@testable import ReadingList

struct StreakTests {
    private let streak: Streak
    private let monday = Date(timeIntervalSince1970: 1_772_452_800)

    init() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        streak = Streak(defaults: UserDefaults(suiteName: UUID().uuidString)!, calendar: calendar)
    }

    @Test func growsOnceADay() {
        streak.read(on: monday)
        streak.read(on: monday.addingTimeInterval(3_600))
        #expect(streak.days(on: monday) == 1)
        streak.read(on: monday.addingTimeInterval(86_400))
        #expect(streak.days(on: monday.addingTimeInterval(86_400)) == 2)
    }

    @Test func endsAfterADayWithoutReading() {
        streak.read(on: monday)
        #expect(streak.days(on: monday.addingTimeInterval(2 * 86_400)) == 0)
    }
}
