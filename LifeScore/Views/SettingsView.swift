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
                "Замінити всі дані?",
                isPresented: Binding(
                    get: { pendingImport != nil },
                    set: { if !$0 { pendingImport = nil } }
                ),
                presenting: pendingImport
            ) { backup in
                Button("Скасувати", role: .cancel) {}
                Button("Замінити", role: .destructive) { restore(backup) }
            } message: { backup in
                Text(importSummary(backup))
            }
            .alert(item: $resultMessage) { message in
                Alert(title: Text(message.title), message: Text(message.text))
            }
            .navigationTitle("Налаштування")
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
                    Label("Звички та показники", systemImage: "list.bullet")
                }
            } footer: {
                Text("Додавай, змінюй, видаляй і переставляй звички та показники.")
            }

            Section {
                Toggle(isOn: $reminderEnabled) {
                    Label("Щоденне нагадування", systemImage: "bell.badge")
                }
                DatePicker("Час", selection: reminderTime, displayedComponents: .hourAndMinute)
                    .disabled(!reminderEnabled)
            } header: {
                Text("Нагадування")
            } footer: {
                Text("Щодня в цей час прийде сповіщення заповнити звички й вагу.")
            }

            if notificationsDenied {
                Section {
                    Text("Сповіщення для LifeScore вимкнені в налаштуваннях iPhone.")
                    Button("Відкрити налаштування iPhone") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            openURL(url)
                        }
                    }
                }
            }

            Section("Вигляд") {
                Toggle(isOn: $darkMode) {
                    Label("Темна тема", systemImage: "moon.fill")
                }
            }

            Section {
                Button {
                    export()
                } label: {
                    Label("Експортувати дані", systemImage: "square.and.arrow.up")
                }
                Button {
                    showingImporter = true
                } label: {
                    Label("Імпортувати з файлу", systemImage: "square.and.arrow.down")
                }
            } header: {
                Text("Дані")
            } footer: {
                Text("Усі звички, відмітки й показники в одному файлі. Збережи його у «Файли», iCloud Drive чи надішли собі: так дані переживуть і видалення апки, і новий телефон.")
            }

            Section {
                VStack(alignment: .leading, spacing: 10) {
                    Label("Чесне слово", systemImage: "heart.fill")
                        .font(.headline)
                        .foregroundStyle(Color.lifeGreen)
                    Text("LifeScore ніколи не стане платним і в ньому ніколи не буде реклами. Користуйся хоч усе життя.")
                    Text("Єдине, за що я плачу, це 99 $ на рік, щоб апка жила в App Store. Тож якщо захочеш мене підтримати, пиши в Telegram, скину реквізити\u{00A0}😇")
                        .foregroundStyle(.secondary)
                }
                .font(.subheadline)
                .padding(.vertical, 4)

                Link(destination: URL(string: "https://t.me/popeliuhaqa")!) {
                    Label("Написати @popeliuhaqa", systemImage: "paperplane.fill")
                }
            }

            Section {
                LabeledContent("Версія", value: appVersion)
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
            resultMessage = ResultMessage(title: "Не вдалося експортувати", text: error.localizedDescription)
        }
    }

    private func handleImport(_ result: Result<URL, Error>) {
        do {
            pendingImport = try Backup.read(from: result.get())
        } catch {
            resultMessage = ResultMessage(title: "Не вдалося відкрити файл", text: error.localizedDescription)
        }
    }

    private func importSummary(_ backup: LifeScoreBackup) -> String {
        let date = backup.exportedAt.formatted(.dateTime.day().month(.wide).year())
        return "Файл від \(date): звичок \(backup.habits.count), відміток \(backup.completionCount), "
            + "показників \(backup.metrics.count), їхніх записів \(backup.entryCount).\n\n"
            + "Поточні дані буде замінено. Якщо хочеш їх зберегти, спершу зроби експорт."
    }

    private func restore(_ backup: LifeScoreBackup) {
        do {
            try Backup.restore(backup, into: modelContext)
            reminderMinutes = backup.settings.reminderMinutes
            darkMode = backup.settings.darkMode
            resultMessage = ResultMessage(title: "Готово", text: "Дані з файлу відновлено.")
        } catch {
            resultMessage = ResultMessage(title: "Не вдалося імпортувати", text: error.localizedDescription)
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
