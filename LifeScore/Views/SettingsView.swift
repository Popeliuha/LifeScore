import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct SettingsView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @Environment(\.modelContext) private var modelContext

    @AppStorage("reminderEnabled") private var reminderEnabled = false
    /// Minutes after midnight; 21:00 by default.
    @AppStorage("reminderMinutes") private var reminderMinutes = 21 * 60
    @AppStorage("darkMode") private var darkMode = false
    @AppStorage(HealthSync.weightKey) private var healthWeight = false
    @AppStorage(HealthSync.stepsKey) private var healthSteps = false
    @AppStorage(HealthSync.stepGoalKey) private var stepGoal = HealthSync.defaultStepGoal
    @State private var notificationsDenied = false
    @State private var path: [Route] = DebugLaunch.screen == "habits" ? [.habits] : []
    @State private var exportFile: ExportFile?
    @State private var showingImporter = false
    @State private var pendingImport: LifeScoreBackup?
    @State private var resultMessage: ResultMessage?

    enum Route: Hashable {
        case habits
    }

    struct ExportFile: Identifiable {
        let url: URL
        var id: URL { url }
    }

    struct ResultMessage: Identifiable {
        let title: String
        let text: String
        var id: String { title + text }
    }

    private var reminderTime: Binding<Date> {
        Binding(
            get: {
                let today = DateHelpers.startOfDay(Date())
                return DateHelpers.adding(.minute, reminderMinutes, to: today)
            },
            set: { date in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
                reminderMinutes = (parts.hour ?? 21) * 60 + (parts.minute ?? 0)
            }
        )
    }

    /// Switching redraws the whole app (RootView's identity), so the reminder
    /// is rescheduled right here, while its text can still be re-read.
    private var languageSelection: Binding<AppLanguage> {
        Binding(
            get: { AppLanguage.current },
            set: { language in
                AppLanguage.select(language)
                if reminderEnabled { Reminder.schedule(atMinutes: reminderMinutes) }
            }
        )
    }

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollViewReader { proxy in
                form
                    .onAppear {
                        if DebugLaunch.screen == "settings-bottom" {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                proxy.scrollTo("bottom", anchor: .bottom)
                            }
                        }
                    }
            }
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .habits: HabitListView()
                }
            }
            .sheet(item: $exportFile) { file in
                ActivityView(items: [file.url])
                    .presentationDetents([.medium, .large])
                    .ignoresSafeArea()
            }
            .fileImporter(isPresented: $showingImporter, allowedContentTypes: [.json]) { result in
                handleImport(result)
            }
            .alert(
                tr("settings.data.replaceTitle"),
                isPresented: Binding(
                    get: { pendingImport != nil },
                    set: { if !$0 { pendingImport = nil } }
                ),
                presenting: pendingImport
            ) { backup in
                Button(tr("common.cancel"), role: .cancel) {}
                Button(tr("settings.data.replace"), role: .destructive) { restore(backup) }
            } message: { backup in
                Text(importSummary(backup))
            }
            .alert(item: $resultMessage) { message in
                Alert(title: Text(message.title), message: Text(message.text))
            }
            .navigationTitle(tr("tab.settings"))
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: reminderEnabled) { _, isOn in
                if isOn {
                    enableReminder()
                } else {
                    Reminder.cancel()
                }
            }
            .onChange(of: reminderMinutes) { _, minutes in
                if reminderEnabled { Reminder.schedule(atMinutes: minutes) }
            }
            .onChange(of: healthWeight) { _, isOn in
                if isOn { connectHealth() }
            }
            .onChange(of: healthSteps) { _, isOn in
                if isOn { connectHealth() }
            }
            .onChange(of: stepGoal) { _, _ in
                if healthSteps { Task { await HealthSync.sync(context: modelContext) } }
            }
            .onChange(of: scenePhase) { _, phase in
                // Back from the iPhone Settings app: the answer may have changed.
                if phase == .active { Task { await refreshPermission() } }
            }
            .task { await refreshPermission() }
        }
    }

    private var form: some View {
        Form {
            Section {
                NavigationLink(value: Route.habits) {
                    Label(tr("habits.title"), systemImage: "list.bullet")
                }
            } footer: {
                Text(tr("habits.footer"))
            }

            Section {
                Toggle(isOn: $reminderEnabled) {
                    Label(tr("settings.reminder.toggle"), systemImage: "bell.badge")
                }
                DatePicker(tr("settings.reminder.time"), selection: reminderTime, displayedComponents: .hourAndMinute)
                    .disabled(!reminderEnabled)
            } header: {
                Text(tr("settings.reminder.header"))
            } footer: {
                Text(tr("settings.reminder.footer"))
            }

            if notificationsDenied {
                Section {
                    Text(tr("settings.reminder.denied"))
                    Button(tr("settings.reminder.openSettings")) {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            openURL(url)
                        }
                    }
                }
            }

            if HealthSync.isAvailable {
                Section {
                    Toggle(isOn: $healthWeight) {
                        Label(tr("settings.health.weight"), systemImage: "scalemass")
                    }
                    Toggle(isOn: $healthSteps) {
                        Label(tr("settings.health.steps"), systemImage: "figure.walk")
                    }
                    if healthSteps {
                        Stepper(value: $stepGoal, in: 1_000 ... 50_000, step: 1_000) {
                            LabeledContent(tr("settings.health.goal"), value: stepGoal.formatted(.number.locale(AppLanguage.current.locale)))
                        }
                    }
                } header: {
                    Text(tr("settings.health.header"))
                } footer: {
                    Text(tr("settings.health.footer"))
                }
            }

            Section {
                Picker(selection: languageSelection) {
                    ForEach(AppLanguage.allCases) { language in
                        Text(verbatim: language.nativeName).tag(language)
                    }
                } label: {
                    Label(tr("settings.language.title"), systemImage: "globe")
                }
            } footer: {
                Text(tr("settings.language.footer"))
            }

            Section(tr("settings.appearance.header")) {
                Toggle(isOn: $darkMode) {
                    Label(tr("settings.appearance.darkMode"), systemImage: "moon.fill")
                }
            }

            Section {
                Button {
                    export()
                } label: {
                    Label(tr("settings.data.export"), systemImage: "square.and.arrow.up")
                }
                Button {
                    showingImporter = true
                } label: {
                    Label(tr("settings.data.import"), systemImage: "square.and.arrow.down")
                }
            } header: {
                Text(tr("settings.data.header"))
            } footer: {
                Text(tr("settings.data.footer"))
            }

            Section {
                VStack(alignment: .leading, spacing: 10) {
                    Label(tr("settings.promise.title"), systemImage: "heart.fill")
                        .font(.headline)
                        .foregroundStyle(Color.lifeGreen)
                    Text(tr("settings.promise.free"))
                    Text(tr("settings.promise.contact"))
                        .foregroundStyle(.secondary)
                }
                .font(.subheadline)
                .padding(.vertical, 4)

                Link(destination: URL(string: "https://t.me/popeliuhaqa")!) {
                    Label(tr("settings.promise.telegram"), systemImage: "paperplane.fill")
                }
            }

            Section {
                LabeledContent(tr("settings.version"), value: appVersion)
                    .id("bottom")
            }
        }
    }

    // MARK: Export / import

    private func export() {
        do {
            let settings = LifeScoreBackup.Settings(
                reminderMinutes: reminderMinutes,
                darkMode: darkMode
            )
            let backup = try Backup.make(context: modelContext, settings: settings)
            exportFile = ExportFile(url: try Backup.writeFile(backup))
        } catch {
            resultMessage = ResultMessage(title: tr("settings.data.exportFailed"), text: error.localizedDescription)
        }
    }

    private func handleImport(_ result: Result<URL, Error>) {
        do {
            pendingImport = try Backup.read(from: result.get())
        } catch {
            resultMessage = ResultMessage(title: tr("settings.data.openFailed"), text: error.localizedDescription)
        }
    }

    private func importSummary(_ backup: LifeScoreBackup) -> String {
        let date = backup.exportedAt.formatted(.dateTime.day().month(.wide).year().locale(AppLanguage.current.locale))
        return tr(
            "settings.data.importSummary",
            date, backup.habits.count, backup.completionCount, backup.metrics.count, backup.entryCount
        ) + "\n\n" + tr("settings.data.importWarning")
    }

    private func restore(_ backup: LifeScoreBackup) {
        do {
            try Backup.restore(backup, into: modelContext)
            reminderMinutes = backup.settings.reminderMinutes
            darkMode = backup.settings.darkMode
            resultMessage = ResultMessage(title: tr("common.done"), text: tr("settings.data.restored"))
        } catch {
            resultMessage = ResultMessage(title: tr("settings.data.importFailed"), text: error.localizedDescription)
        }
    }

    // MARK: Health

    private func connectHealth() {
        Task {
            if await HealthSync.requestAccess() {
                await HealthSync.sync(context: modelContext, days: 30)
            } else {
                healthWeight = false
                healthSteps = false
            }
        }
    }

    // MARK: Reminder

    private func enableReminder() {
        Task {
            if await Reminder.requestPermission() {
                notificationsDenied = false
                Reminder.schedule(atMinutes: reminderMinutes)
            } else {
                reminderEnabled = false
                notificationsDenied = true
            }
        }
    }

    private func refreshPermission() async {
        notificationsDenied = await Reminder.isDenied()
        if notificationsDenied && reminderEnabled {
            reminderEnabled = false
        }
    }
}
