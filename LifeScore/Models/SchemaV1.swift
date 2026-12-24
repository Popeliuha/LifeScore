import Foundation
import SwiftData

/// Schema 1.0.0, as released in builds 1.0 (1)–(3). FROZEN: these classes
/// describe how older stores are laid out, so SwiftData can migrate them.
/// Never edit them; change the current schema instead (see Schema.swift).
enum SchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }

    static var models: [any PersistentModel.Type] {
        [Habit.self, HabitCompletion.self, Metric.self, MetricEntry.self]
    }

    @Model
    final class Habit {
        var name: String
        var score: Int
        var displayOrder: Int
        var statsRaw: String = ""
        var affectsHP: Bool = false

        @Relationship(deleteRule: .cascade, inverse: \HabitCompletion.habit)
        var completions: [HabitCompletion] = []

        init(name: String, score: Int, displayOrder: Int = 0) {
            self.name = name
            self.score = score
            self.displayOrder = displayOrder
        }
    }

    @Model
    final class HabitCompletion {
        var date: Date
        var count: Int = 1
        var habit: Habit?

        init(date: Date, count: Int = 1, habit: Habit? = nil) {
            self.date = date
            self.count = count
            self.habit = habit
        }
    }

    @Model
    final class Metric {
        var name: String
        var unit: String
        var displayOrder: Int

        @Relationship(deleteRule: .cascade, inverse: \MetricEntry.metric)
        var entries: [MetricEntry] = []

        init(name: String, unit: String = "", displayOrder: Int = 0) {
            self.name = name
            self.unit = unit
            self.displayOrder = displayOrder
        }
    }

    @Model
    final class MetricEntry {
        var date: Date
        var value: Double
        var metric: Metric?

        init(date: Date, value: Double, metric: Metric? = nil) {
            self.date = date
            self.value = value
            self.metric = metric
        }
    }
}
