import Foundation
import SwiftData

// The stored data model, versioned so every release can open the data an
// older release saved.
//
// Rules:
// - A released schema version is frozen: never edit its models again, not
//   even to add a property with a default. A frozen version that no longer
//   matches what it saved makes SwiftData reject the store as an unknown
//   version.
// - Any change to stored properties or models of the current schema after
//   it has shipped (TestFlight counts) means a new version:
//   1. Copy the current model classes, stored properties only, into a new
//      frozen file like SchemaV1.swift (e.g. SchemaV2.swift).
//   2. Switch Habit.swift etc. to `extension SchemaV3 { ... }` and make the
//      change there.
//   3. Add `enum SchemaV3: VersionedSchema` below and point the typealiases
//      and `CurrentSchema` at it.
//   4. Append it to `LifeScoreMigrationPlan.schemas` and add a stage:
//      `.lightweight(fromVersion: SchemaV2.self, toVersion: SchemaV3.self)`,
//      or `.custom(...)` when values have to be converted.
//   5. Install the previous build with data, then the new one over it, and
//      check the data is still there (no backup-* store files appear).
//   6. Bump `LifeScoreBackup.currentFormat` if the export file changes.

/// 2.0.0: HabitCompletion.markedAt, so HP follows the order marks were made.
enum SchemaV2: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(2, 0, 0) }

    static var models: [any PersistentModel.Type] {
        [Habit.self, HabitCompletion.self, Metric.self, MetricEntry.self]
    }
}

/// The schema this build reads and writes.
typealias CurrentSchema = SchemaV2

typealias Habit = CurrentSchema.Habit
typealias HabitCompletion = CurrentSchema.HabitCompletion
typealias Metric = CurrentSchema.Metric
typealias MetricEntry = CurrentSchema.MetricEntry

/// How a store saved by any older release is brought up to CurrentSchema.
enum LifeScoreMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self, SchemaV2.self] }

    static var stages: [MigrationStage] {
        [
            // New column with a default: old marks get distantPast and keep
            // the old order (gains before losses within a day).
            .lightweight(fromVersion: SchemaV1.self, toVersion: SchemaV2.self),
        ]
    }
}
