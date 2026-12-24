import Foundation
import SwiftData

extension SchemaV2 {
    @Model
    final class HabitCompletion {
        var date: Date
        /// How many times the habit happened that day. The default keeps
        /// completions saved before this field existed at 1 on migration.
        var count: Int = 1
        var habit: Habit?
        /// When the mark was last set or changed. HP replays a day's marks in
        /// this order. Marks from schema 1 have distantPast.
        var markedAt: Date = Date.distantPast

        init(date: Date, count: Int = 1, habit: Habit? = nil, markedAt: Date = Date()) {
            self.date = date
            self.count = count
            self.habit = habit
            self.markedAt = markedAt
        }
    }
}
