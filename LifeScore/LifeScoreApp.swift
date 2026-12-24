import SwiftUI
import SwiftData

@main
struct LifeScoreApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @AppStorage("darkMode") private var darkMode = false
    /// "" until the first-launch language screen is answered.
    @AppStorage(AppLanguage.storageKey) private var appLanguage = ""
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
    /// `-demo showcase`: a year of getting better, for App Store screenshots:
    /// habits grow steadier towards today, cigarettes quit ~110 days ago,
    /// weight goes down over the last two months. Only on an empty history.
    private static func seedShowcase(context: ModelContext) {
        guard UserDefaults.standard.string(forKey: "demo") == "showcase",
              (try? context.fetchCount(FetchDescriptor<HabitCompletion>())) == 0,
              let habits = try? context.fetch(FetchDescriptor<Habit>()),
              let weight = try? context.fetch(FetchDescriptor<Metric>()).first(where: { $0.name == "Вага" })
        else { return }

        let chance: [String: Int] = [
            "Силові": 45, "Біг": 40, "Йога": 35, "Кроки": 80, "Вітаміни": 85,
            "Навчання": 60, "Ін. мова": 70, "Медитація": 55, "Книги": 80,
            "Кава": 30, "Сіги": 0, "Алкоголь": 6, "Нерви": 8,
            "Цукор": 10, "Глютен": 8, "Молочка": 10,
        ]
        let today = DateHelpers.startOfDay(Date())
        var seed: UInt64 = 42
        func roll() -> Int {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Int((seed >> 33) % 100)
        }
        let yearDays = DateHelpers.daysBetween(DateHelpers.startOfYear(today), today) + 1
        for daysAgo in 0 ..< yearDays {
            let day = DateHelpers.adding(.day, -daysAgo, to: today)
            // 0 today … 1 on January 1st: early in the year is shakier.
            let past = Double(daysAgo) / Double(max(yearDays - 1, 1))
            func chanceToday(_ habit: Habit) -> Int {
                if habit.name == "Сіги" { return daysAgo > 110 ? 55 : 0 }
                if habit.name == "Вітаміни", daysAgo < 55 { return 100 }
                let base = Double(chance[habit.name] ?? 0)
                return Int(habit.isHarmful ? base * (1 + 0.5 * past) : base * (1 - 0.45 * past))
            }
            for habit in habits where roll() < chanceToday(habit) {
                let count = habit.name == "Кроки" && roll() < 30 ? 2 : 1
                context.insert(HabitCompletion(date: day, count: count, habit: habit))
            }
            if daysAgo < 62, daysAgo % 2 == 0 || daysAgo < 3 {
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
            Group {
                if AppLanguage(rawValue: appLanguage) == nil {
                    LanguagePickerView()
                } else {
                    // A new identity redraws every screen in the new language.
                    RootView().id(appLanguage)
                }
            }
            .environment(\.locale, AppLanguage.current.locale)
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

    private static func seedDefaultHabits(context: ModelContext) {
        let existingCount = (try? context.fetchCount(FetchDescriptor<Habit>())) ?? 0
        guard existingCount == 0 else { return }

        // Stored by their Ukrainian names; shown in the app's language
        // through the same pairs (Habit.displayName).
        for (index, preset) in DefaultContent.shared.habits.enumerated() {
            context.insert(Habit(
                name: preset.uk,
                score: preset.score,
                displayOrder: index,
                stats: preset.stats.compactMap(Stat.init(rawValue:)),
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
            for (index, preset) in DefaultContent.shared.metrics.enumerated() {
                context.insert(Metric(name: preset.uk, unit: preset.unitUk, displayOrder: index))
            }
            try? context.save()
        }
        UserDefaults.standard.set(true, forKey: flag)
    }
}
