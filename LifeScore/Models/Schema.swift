import Foundation
import SwiftData

// The stored data model, versioned so every release can open the data an
// older release saved.
//
// Rules:
// - A released schema version is frozen: never edit its models again.
// - Adding a property with a default value, or a new model, needs no new
//   version: SwiftData migrates that by itself.
// - Renaming a property, changing its type, splitting or merging models
//   needs a new version:
//   1. Copy the four model files into `extension SchemaV2 { ... }` and make
//      the change there; keep the SchemaV1 copies exactly as they are.
//   2. Add `enum SchemaV2: VersionedSchema` (version 2.0.0) below.
//   3. Point the typealiases and `CurrentSchema` at SchemaV2.
//   4. Add SchemaV2 to `LifeScoreMigrationPlan.schemas` and a stage
//      `.lightweight(fromVersion: SchemaV1.self, toVersion: SchemaV2.self)`,
//      or `.custom(...)` when values have to be converted.
//   5. Bump `LifeScoreBackup.currentFormat` if the export file changes.

/// The first released schema.
enum SchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }

    static var models: [any PersistentModel.Type] {
        [Habit.self, HabitCompletion.self, Metric.self, MetricEntry.self]
    }
}

/// The schema this build reads and writes.
typealias CurrentSchema = SchemaV1

typealias Habit = CurrentSchema.Habit
typealias HabitCompletion = CurrentSchema.HabitCompletion
typealias Metric = CurrentSchema.Metric
typealias MetricEntry = CurrentSchema.MetricEntry

/// How a store saved by any older release is brought up to CurrentSchema.
enum LifeScoreMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}
