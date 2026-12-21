import Foundation

enum DateHelpers {
    private static var calendar: Calendar {
        var cal = Calendar.current
        cal.locale = Locale(identifier: "uk_UA")
        return cal
    }

    static func startOfDay(_ date: Date) -> Date {
        calendar.startOfDay(for: date)
    }

    private static let ukrainian = Locale(identifier: "uk_UA")

    /// Monday of the week containing `date`.
    static func startOfWeek(_ date: Date) -> Date {
        var cal = calendar
        cal.firstWeekday = 2
        let components = cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return cal.date(from: components).map(cal.startOfDay) ?? startOfDay(date)
    }

    static func daysInWeek(startingAt weekStart: Date) -> [Date] {
        (0 ..< 7).compactMap { calendar.date(byAdding: .day, value: $0, to: weekStart) }
    }

    static func adding(_ component: Calendar.Component, _ value: Int, to date: Date) -> Date {
        calendar.date(byAdding: component, value: value, to: date) ?? date
    }

    /// Whole days from `a` to `b`, by calendar day.
    static func daysBetween(_ a: Date, _ b: Date) -> Int {
        calendar.dateComponents([.day], from: startOfDay(a), to: startOfDay(b)).day ?? 0
    }

    static func addingWeeks(_ weeks: Int, to date: Date) -> Date {
        calendar.date(byAdding: .weekOfYear, value: weeks, to: date) ?? date
    }

    /// "21 – 27 грудня 2026 р." or "29 груд. – 4 січ. 2027 р." across months.
    static func weekTitle(startingAt weekStart: Date) -> String {
        let weekEnd = calendar.date(byAdding: .day, value: 6, to: weekStart) ?? weekStart
        let formatter = DateIntervalFormatter()
        formatter.locale = ukrainian
        formatter.calendar = calendar
        let sameMonth = calendar.isDate(weekStart, equalTo: weekEnd, toGranularity: .month)
        formatter.dateTemplate = sameMonth ? "dMMMMy" : "dMMMy"
        return formatter.string(from: weekStart, to: weekEnd)
    }

    /// "пн", "вт", …
    static func weekdayShort(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = ukrainian
        formatter.setLocalizedDateFormatFromTemplate("EEEEEE")
        return formatter.string(from: date)
    }

    static func startOfMonth(_ date: Date) -> Date {
        let components = calendar.dateComponents([.year, .month], from: date)
        return calendar.date(from: components) ?? startOfDay(date)
    }

    static func startOfYear(_ date: Date) -> Date {
        let components = calendar.dateComponents([.year], from: date)
        return calendar.date(from: components) ?? startOfDay(date)
    }

    static func daysInMonth(startingAt monthStart: Date) -> [Date] {
        let count = calendar.range(of: .day, in: .month, for: monthStart)?.count ?? 30
        return (0 ..< count).compactMap { calendar.date(byAdding: .day, value: $0, to: monthStart) }
    }

    static func monthsInYear(startingAt yearStart: Date) -> [Date] {
        (0 ..< 12).compactMap { calendar.date(byAdding: .month, value: $0, to: yearStart) }
    }

    /// "Грудень 2026"
    static func monthTitle(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = ukrainian
        formatter.dateFormat = "LLLL yyyy"
        return formatter.string(from: date).capitalized(with: ukrainian)
    }

    /// "2026"
    static func yearTitle(_ date: Date) -> String {
        String(calendar.component(.year, from: date))
    }

    /// "січ", "лют", … always three letters, to fit twelve on a phone axis.
    static func monthShort(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = ukrainian
        formatter.dateFormat = "LLLL"
        return String(formatter.string(from: date).prefix(3))
    }

    static func isSameMonth(_ a: Date, _ b: Date) -> Bool {
        calendar.isDate(a, equalTo: b, toGranularity: .month)
    }

    static func isSameYear(_ a: Date, _ b: Date) -> Bool {
        calendar.isDate(a, equalTo: b, toGranularity: .year)
    }

    static func dayNumber(_ date: Date) -> String {
        String(calendar.component(.day, from: date))
    }

    static func isSameDay(_ a: Date, _ b: Date) -> Bool {
        calendar.isDate(a, inSameDayAs: b)
    }

    static func isToday(_ date: Date) -> Bool {
        calendar.isDateInToday(date)
    }
}