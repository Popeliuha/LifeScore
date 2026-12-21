import Foundation
import SwiftData

extension SchemaV1 {
    @Model
    final class HabitCompletion {
        var date: Date
        /// How many times the habit happened that day. The default keeps
        /// completions saved before this field existed at 1 on migration.
        var count: Int = 1
        var habit: Habit?

        init(date: Date, count: Int = 1, habit: Habit? = nil) {
            self.date = date
            self.count = count
            self.habit = habit
        }
    }
}
