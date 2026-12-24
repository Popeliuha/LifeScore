import Foundation
import SwiftData

/// Everything the user has entered, as one JSON file they can keep outside
/// the app and load back later (after reinstalling, on a new phone…).
///
/// Days are written as "2026-12-21" rather than timestamps, so a mark stays
/// on the same day when the file is opened in another time zone.
struct LifeScoreBackup: Codable {
    /// Bump when the file layout changes; keep reading older formats.
    static let currentFormat = 1

    var format: Int
    var exportedAt: Date
    var settings: Settings
    var habits: [HabitRecord]
    var metrics: [MetricRecord]

    struct Settings: Codable {
        var reminderMinutes: Int
        var darkMode: Bool
    }

    struct HabitRecord: Codable {
        var name: String
        var score: Int
        var displayOrder: Int
        var stats: [String]
        var affectsHP: Bool
        var completions: [CompletionRecord]
    }

    struct CompletionRecord: Codable {
        var day: String
        var count: Int
        /// Order of marks within a day (HP). Missing in older files.
        var markedAt: Date?
    }

    struct MetricRecord: Codable {
        var name: String
        var unit: String
        var displayOrder: Int
        var entries: [EntryRecord]
    }

    struct EntryRecord: Codable {
        var day: String
        var value: Double
    }

    var completionCount: Int { habits.reduce(0) { $0 + $1.completions.count } }
    var entryCount: Int { metrics.reduce(0) { $0 + $1.entries.count } }
}

enum BackupError: LocalizedError {
    case unreadable
    case newerFormat

    var errorDescription: String? {
        switch self {
        case .unreadable: tr("Це не файл LifeScore або він пошкоджений.")
        case .newerFormat: tr("Файл зроблено новішою версією LifeScore. Онови апку й спробуй ще раз.")
        }
    }
}

enum Backup {
    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static func dayString(_ date: Date) -> String {
        dayFormatter.string(from: date)
    }

    private static func date(fromDay day: String) -> Date? {
        dayFormatter.date(from: day).map(DateHelpers.startOfDay)
    }

    // MARK: Export

    static func make(context: ModelContext, settings: LifeScoreBackup.Settings) throws -> LifeScoreBackup {
        let habits = try context.fetch(FetchDescriptor<Habit>(sortBy: [SortDescriptor(\.displayOrder)]))
        let metrics = try context.fetch(FetchDescriptor<Metric>(sortBy: [SortDescriptor(\.displayOrder)]))

        return LifeScoreBackup(
            format: LifeScoreBackup.currentFormat,
            exportedAt: Date(),
            settings: settings,
            habits: habits.map { habit in
                LifeScoreBackup.HabitRecord(
                    name: habit.name,
                    score: habit.score,
                    displayOrder: habit.displayOrder,
                    stats: habit.stats.map(\.rawValue),
                    affectsHP: habit.affectsHP,
                    completions: habit.completions
                        .sorted { $0.date < $1.date }
                        .map { .init(day: dayString($0.date), count: $0.count, markedAt: $0.markedAt) }
                )
            },
            metrics: metrics.map { metric in
                LifeScoreBackup.MetricRecord(
                    name: metric.name,
                    unit: metric.unit,
                    displayOrder: metric.displayOrder,
                    entries: metric.entries
                        .sorted { $0.date < $1.date }
                        .map { .init(day: dayString($0.date), value: $0.value) }
                )
            }
        )
    }

    static func encode(_ backup: LifeScoreBackup) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(backup)
    }

    /// Writes the backup to a temporary file named like
    /// "LifeScore 2026-12-21.json", ready to hand to the share sheet.
    static func writeFile(_ backup: LifeScoreBackup) throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appending(path: "LifeScore \(dayString(backup.exportedAt)).json")
        try encode(backup).write(to: url, options: .atomic)
        return url
    }

    // MARK: Import

    static func decode(_ data: Data) throws -> LifeScoreBackup {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let backup: LifeScoreBackup
        do {
            backup = try decoder.decode(LifeScoreBackup.self, from: data)
        } catch {
            throw BackupError.unreadable
        }
        guard backup.format <= LifeScoreBackup.currentFormat else { throw BackupError.newerFormat }
        return backup
    }

    static func read(from url: URL) throws -> LifeScoreBackup {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        return try decode(Data(contentsOf: url))
    }

    /// Replaces every habit, mark, metric and entry with the backup's.
    /// Settings are applied by the caller (they live in UserDefaults).
    static func restore(_ backup: LifeScoreBackup, into context: ModelContext) throws {
        do {
            try replaceAll(with: backup, in: context)
        } catch {
            context.rollback()
            throw error
        }
        // A restored file decides which metrics exist; don't add "Вага" back.
        UserDefaults.standard.set(true, forKey: "didSeedDefaultMetrics")
    }

    private static func replaceAll(with backup: LifeScoreBackup, in context: ModelContext) throws {
        // Completions and entries go with their habit or metric (cascade).
        for habit in try context.fetch(FetchDescriptor<Habit>()) { context.delete(habit) }
        for metric in try context.fetch(FetchDescriptor<Metric>()) { context.delete(metric) }
        // Orphans, if any were ever left behind.
        for completion in try context.fetch(FetchDescriptor<HabitCompletion>()) { context.delete(completion) }
        for entry in try context.fetch(FetchDescriptor<MetricEntry>()) { context.delete(entry) }

        for record in backup.habits {
            let habit = Habit(
                name: record.name,
                score: record.score,
                displayOrder: record.displayOrder,
                stats: record.stats.compactMap(Stat.init(rawValue:)),
                affectsHP: record.affectsHP
            )
            context.insert(habit)
            for mark in record.completions {
                guard let day = date(fromDay: mark.day), mark.count > 0 else { continue }
                context.insert(HabitCompletion(
                    date: day, count: mark.count, habit: habit, markedAt: mark.markedAt ?? .distantPast
                ))
            }
        }

        for record in backup.metrics {
            let metric = Metric(name: record.name, unit: record.unit, displayOrder: record.displayOrder)
            context.insert(metric)
            for entry in record.entries {
                guard let day = date(fromDay: entry.day) else { continue }
                context.insert(MetricEntry(date: day, value: entry.value, metric: metric))
            }
        }

        try context.save()
    }
}
