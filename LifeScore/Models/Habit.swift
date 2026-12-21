import Foundation
import SwiftData

extension SchemaV1 {
    @Model
    final class Habit {
        var name: String
        var score: Int
        var displayOrder: Int
        /// Comma-separated raw values of the stats this habit feeds; empty means none.
        var statsRaw: String = ""
        /// Whether this habit's points (score × count) also change HP (health).
        var affectsHP: Bool = false

        @Relationship(deleteRule: .cascade, inverse: \HabitCompletion.habit)
        var completions: [HabitCompletion] = []

        var isHarmful: Bool { score < 0 }

        /// Stats in Stat.allCases order.
        var stats: [Stat] {
            get {
                let raw = Set(statsRaw.split(separator: ",").map(String.init))
                return Stat.allCases.filter { raw.contains($0.rawValue) }
            }
            set { statsRaw = newValue.map(\.rawValue).joined(separator: ",") }
        }

        init(name: String, score: Int, displayOrder: Int = 0, stats: [Stat] = [], affectsHP: Bool = false) {
            self.name = name
            self.score = score
            self.displayOrder = displayOrder
            self.statsRaw = stats.map(\.rawValue).joined(separator: ",")
            self.affectsHP = affectsHP
        }
    }
}
