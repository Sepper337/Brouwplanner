import Foundation

enum BrewDateRules {
    static func isBottlingDateValid(
        _ bottlingDate: Date,
        brewDate: Date?,
        calendar: Calendar = .current
    ) -> Bool {
        guard let brewDate else {
            return true
        }
        return calendar.startOfDay(for: bottlingDate) > calendar.startOfDay(for: brewDate)
    }

    static func minimumBottlingDate(
        after brewDate: Date?,
        calendar: Calendar = .current
    ) -> Date? {
        guard let brewDate,
              let nextDay = calendar.date(
                  byAdding: .day,
                  value: 1,
                  to: calendar.startOfDay(for: brewDate)
              ) else {
            return nil
        }
        return calendar.startOfDay(for: nextDay)
    }
}
