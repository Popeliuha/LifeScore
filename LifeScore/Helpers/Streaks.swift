import Foundation

/// A habit's longest run of days and the run going on now.
/// Useful habit: days in a row with a mark. Harmful habit: days in a row
/// without one, counted from the first day anything was marked in the app;
/// only days with some other mark count as clean, and days with no marks
/// at all are skipped (neither add nor break).
struct HabitStreak: Identifiable {
    let habit: Habit
    let best: Int
    let current: Int

    var id: ObjectIdentifier { ObjectIdentifier(habit) }
    var isOngoing: Bool { current >= Streaks.achievement }
    /// The streak shown: the one going on now, otherwise the record.
    var shown: Int { isOngoing ? current : best }
    var tier: TrophyTier { TrophyTier(days: shown) }
}

/// Trophy for a streak: bronze from 10 days, silver from 25, gold from 50,
/// diamond from 100.
enum TrophyTier {
    case bronze, silver, gold, diamond

    init(days: Int) {
        switch days {
        case 100...: self = .diamond
        case 50...: self = .gold
        case 25...: self = .silver
        default: self = .bronze
        }
    }
}

enum Streaks {
    /// Days a streak needs to become an achievement.
    static let achievement = 10

    /// Habits whose best streak reached `achievement`: ongoing ones first,
    /// then by length.
    static func achievements(for habits: [Habit], today: Date = Date()) -> [HabitStreak] {
        let firstDay = habits
            .flatMap(\.completions)
            .map(\.date)
            .min()
            .map(DateHelpers.startOfDay)
        guard let firstDay else { return [] }

        // Days with any mark at all: only on those can a harmful habit's
        // absence be trusted (a forgotten app is not a clean day).
        let activeDays = Set(habits.flatMap(\.completions)
            .filter { $0.count > 0 }
            .map { DateHelpers.daysBetween(firstDay, $0.date) })

        return habits
            .map { streak(of: $0, from: firstDay, activeDays: activeDays, today: today) }
            .filter { $0.best >= achievement }
            .sorted { a, b in
                if a.isOngoing != b.isOngoing { return a.isOngoing }
                return a.shown > b.shown
            }
    }

    static func streak(of habit: Habit, from firstDay: Date, activeDays: Set<Int>, today: Date = Date()) -> HabitStreak {
        let todayIndex = DateHelpers.daysBetween(firstDay, today)
        let marked = Set(habit.completions
            .filter { $0.count > 0 }
            .map { DateHelpers.daysBetween(firstDay, $0.date) })

        // Today is still going: an unmarked useful habit or a clean day of a
        // harmful one doesn't decide anything yet, so runs are counted up to
        // yesterday, and today only adds to them (or, for harmful, breaks them).
        var best = 0
        var run = 0
        for index in 0 ..< max(todayIndex, 0) {
            if habit.isHarmful {
                if marked.contains(index) {
                    run = 0
                } else if activeDays.contains(index) {
                    run += 1
                }
                // A day with no marks at all neither adds nor breaks.
            } else {
                run = marked.contains(index) ? run + 1 : 0
            }
            best = max(best, run)
        }

        let markedToday = marked.contains(todayIndex)
        let current: Int
        if habit.isHarmful {
            current = markedToday ? 0 : run
        } else {
            current = markedToday ? run + 1 : run
        }
        return HabitStreak(habit: habit, best: max(best, current), current: current)
    }

    /// "1 день", "3 дні", "12 днів" / "1 day", "12 days".
    static func daysText(_ days: Int) -> String {
        if AppLanguage.current != .uk {
            return tr(days == 1 ? "%lld день" : "%lld днів", days)
        }
        let key: String
        let lastTwo = days % 100
        let last = days % 10
        if last == 1 && lastTwo != 11 {
            key = "%lld день"
        } else if (2 ... 4).contains(last) && !(12 ... 14).contains(lastTwo) {
            key = "%lld дні"
        } else {
            key = "%lld днів"
        }
        return tr(key, days)
    }
}
