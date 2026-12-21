import SwiftUI
import SwiftData

@main
struct LifeScoreApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @AppStorage("darkMode") private var darkMode = false
    let container: ModelContainer

    init() {
        container = Self.makeContainer()
        Self.seedDefaultHabits(context: container.mainContext)
        Self.seedDefaultMetrics(context: container.mainContext)
        #if DEBUG
        Self.seedDemoWeight(context: container.mainContext)
        Self.seedShowcase(context: container.mainContext)
        Self.runBackupLaunchActions(context: container.mainContext)
        #endif
    }

    #if DEBUG
    /// `-demo showcase`: two good months (mostly healthy habits, weight
    /// going down) for App Store screenshots. Only on an empty history.
    private static func seedShowcase(context: ModelContext) {
        guard UserDefaults.standard.string(forKey: "demo") == "showcase",
              (try? context.fetchCount(FetchDescriptor<HabitCompletion>())) == 0,
              let habits = try? context.fetch(FetchDescriptor<Habit>()),
              let weight = try? context.fetch(FetchDescriptor<Metric>()).first(where: { $0.name == "Вага" })
        else { return }

        let chance: [String: Int] = [
            "Силові": 45, "Біг": 40, "Йога": 35, "Кроки": 80, "Вітаміни": 85,
            "Навчання": 60, "Ін. мова": 70, "Медитація": 55, "Книги": 65,
            "Кава": 30, "Сіги": 0, "Алкоголь": 6, "Нерви": 12,
            "Цукор": 15, "Глютен": 8, "Молочка": 10,
        ]
        let today = DateHelpers.startOfDay(Date())
        var seed: UInt64 = 42
        func roll() -> Int {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Int((seed >> 33) % 100)
        }
        for daysAgo in 0 ..< 62 {
            let day = DateHelpers.adding(.day, -daysAgo, to: today)
            for habit in habits where roll() < (chance[habit.name] ?? 0) {
                let count = habit.name == "Кроки" && roll() < 30 ? 2 : 1
                context.insert(HabitCompletion(date: day, count: count, habit: habit))
            }
            if daysAgo % 2 == 0 || daysAgo < 3 {
                let value = 66.4 + Double(daysAgo) * 0.045 + Double(roll() % 4) * 0.1
                context.insert(MetricEntry(date: day, value: (value * 10).rounded() / 10, metric: weight))
            }
        }
        try? context.save()
    }

    /// `-importFrom name.json` restores, then `-exportTo name.json` writes,
    /// a backup in the app's Documents folder: checks the round trip in the
    /// simulator without tapping through the share sheet and file picker.
    private static func runBackupLaunchActions(context: ModelContext) {
        let defaults = UserDefaults.standard
        let documents = URL.documentsDirectory
        do {
            if let name = defaults.string(forKey: "importFrom") {
                let backup = try Backup.decode(Data(contentsOf: documents.appending(path: name)))
                try Backup.restore(backup, into: context)
                defaults.set(backup.settings.reminderMinutes, forKey: "reminderMinutes")
                defaults.set(backup.settings.darkMode, forKey: "darkMode")
            }
            if let name = defaults.string(forKey: "exportTo") {
                let settings = LifeScoreBackup.Settings(
                    reminderMinutes: defaults.object(forKey: "reminderMinutes") as? Int ?? 21 * 60,
                    darkMode: defaults.bool(forKey: "darkMode")
                )
                let backup = try Backup.make(context: context, settings: settings)
                try Backup.encode(backup).write(to: documents.appending(path: name))
            }
        } catch {
            print("Backup launch action failed: \(error)")
        }
    }

    /// `-demo weight` at launch fills five weeks of made-up weigh-ins, for
    /// screenshots in the simulator; `-demo stats` also adds a year of
    /// made-up habit marks. Only when the metric has no entries yet.
    private static func seedDemoWeight(context: ModelContext) {
        let demo = UserDefaults.standard.string(forKey: "demo")
        guard demo == "weight" || demo == "stats",
              let weight = try? context.fetch(FetchDescriptor<Metric>()).first(where: { $0.name == "Вага" }),
              weight.entries.isEmpty else { return }
        let today = DateHelpers.startOfDay(Date())
        for daysAgo in stride(from: 35, through: 0, by: -1) where daysAgo % 2 == 0 || daysAgo < 3 {
            let value = 70.0 + Double(daysAgo) * 0.08 + (daysAgo % 3 == 0 ? 0.3 : 0)
            let date = DateHelpers.adding(.day, -daysAgo, to: today)
            context.insert(MetricEntry(date: date, value: (value * 10).rounded() / 10, metric: weight))
        }
        if demo == "stats", let habits = try? context.fetch(FetchDescriptor<Habit>()) {
            for habit in habits {
                let seed = abs(habit.name.unicodeScalars.reduce(0) { $0 &* 31 &+ Int($1.value) })
                for daysAgo in 0 ..< 365 where (daysAgo &* 7 &+ seed) % 5 < 2 {
                    let date = DateHelpers.adding(.day, -daysAgo, to: today)
                    let count = habit.isHarmful ? 1 + (daysAgo + seed) % 3 : 1
                    context.insert(HabitCompletion(date: date, count: count, habit: habit))
                }
            }
        }
        try? context.save()
    }
    #endif

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(darkMode ? .dark : .light)
        }
        .modelContainer(container)
    }

    private static func makeContainer() -> ModelContainer {
        let schema = Schema(versionedSchema: CurrentSchema.self)
        let storeURL = URL.applicationSupportDirectory.appending(path: "default.store")
        let configuration = ModelConfiguration(url: storeURL)

        do {
            return try ModelContainer(
                for: schema,
                migrationPlan: LifeScoreMigrationPlan.self,
                configurations: configuration
            )
        } catch {
            backUpStoreFiles(at: storeURL)
            do {
                return try ModelContainer(
                    for: schema,
                    migrationPlan: LifeScoreMigrationPlan.self,
                    configurations: configuration
                )
            } catch {
                fatalError("Failed to create ModelContainer: \(error)")
            }
        }
    }

    /// Moves an unreadable store aside instead of deleting it, so the old
    /// habits and completions can still be recovered from the backup.
    private static func backUpStoreFiles(at storeURL: URL) {
        let directory = storeURL.deletingLastPathComponent()
        let baseName = storeURL.lastPathComponent
        let stamp = Int(Date().timeIntervalSince1970)
        for suffix in ["", "-shm", "-wal"] {
            let fileURL = directory.appending(path: baseName + suffix)
            let backupURL = directory.appending(path: "backup-\(stamp)-" + baseName + suffix)
            try? FileManager.default.moveItem(at: fileURL, to: backupURL)
        }
    }

    private struct HabitPreset {
        let name: String
        let score: Int
        let stats: [Stat]
        let affectsHP: Bool
    }

    /// The starting habit set, created on the first launch only.
    private static let habitPresets: [HabitPreset] = [
        HabitPreset(name: "Силові", score: 1, stats: [.strength], affectsHP: true),
        HabitPreset(name: "Біг", score: 1, stats: [.agility, .endurance], affectsHP: true),
        HabitPreset(name: "Йога", score: 1, stats: [.agility], affectsHP: true),
        HabitPreset(name: "Кроки", score: 1, stats: [.endurance], affectsHP: true),
        HabitPreset(name: "Вітаміни", score: 1, stats: [], affectsHP: true),
        HabitPreset(name: "Навчання", score: 1, stats: [.intelligence], affectsHP: false),
        HabitPreset(name: "Ін. мова", score: 1, stats: [.intelligence], affectsHP: false),
        HabitPreset(name: "Медитація", score: 1, stats: [.intelligence], affectsHP: false),
        HabitPreset(name: "Книги", score: 1, stats: [.charisma], affectsHP: false),
        HabitPreset(name: "Кава", score: -1, stats: [], affectsHP: true),
        HabitPreset(name: "Сіги", score: -1, stats: [], affectsHP: true),
        HabitPreset(name: "Алкоголь", score: -1, stats: [], affectsHP: true),
        HabitPreset(name: "Нерви", score: -1, stats: [.charisma], affectsHP: false),
        HabitPreset(name: "Цукор", score: -1, stats: [.charisma], affectsHP: true),
        HabitPreset(name: "Глютен", score: -1, stats: [.charisma], affectsHP: true),
        HabitPreset(name: "Молочка", score: -1, stats: [.charisma], affectsHP: true),
    ]

    private static func seedDefaultHabits(context: ModelContext) {
        let existingCount = (try? context.fetchCount(FetchDescriptor<Habit>())) ?? 0
        guard existingCount == 0 else { return }

        for (index, preset) in habitPresets.enumerated() {
            context.insert(Habit(
                name: preset.name,
                score: preset.score,
                displayOrder: index,
                stats: preset.stats,
                affectsHP: preset.affectsHP
            ))
        }
        try? context.save()
    }

    /// Adds "Вага" once, including on phones that already have habits.
    /// The flag stops it coming back after the user deletes it.
    private static func seedDefaultMetrics(context: ModelContext) {
        let flag = "didSeedDefaultMetrics"
        guard !UserDefaults.standard.bool(forKey: flag) else { return }

        let existingCount = (try? context.fetchCount(FetchDescriptor<Metric>())) ?? 0
        if existingCount == 0 {
            context.insert(Metric(name: "Вага", unit: "кг", displayOrder: 0))
            try? context.save()
        }
        UserDefaults.standard.set(true, forKey: flag)
    }
}
