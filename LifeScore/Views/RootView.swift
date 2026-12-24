import SwiftUI

struct RootView: View {
    @Bindable private var router = AppRouter.shared

    var body: some View {
        TabView(selection: $router.selectedTab) {
            ProfileView()
                .tabItem {
                    Label(tr("Профіль"), systemImage: "person.crop.circle")
                }
                .tag(AppRouter.Tab.profile)
            ChecklistView()
                .tabItem {
                    Label(tr("Чекліст"), systemImage: "checklist")
                }
                .tag(AppRouter.Tab.checklist)
            StatsView()
                .tabItem {
                    Label(tr("Статистика"), systemImage: "chart.bar.xaxis")
                }
                .tag(AppRouter.Tab.stats)
            SettingsView()
                .tabItem {
                    Label(tr("Налаштування"), systemImage: "gearshape")
                }
                .tag(AppRouter.Tab.settings)
        }
    }
}

/// Opens a given screen at launch, for screenshots without tapping:
/// `xcrun simctl launch <device> com.popeliuha.lifescore -screen checklist`
/// (or `checklist-bottom`, `habits`, `stats`, `settings`, `settings-bottom`).
/// Add `-appLanguage en` or `uk` to skip the first-launch language screen.
/// Debug builds only; a normal launch is unaffected.
enum DebugLaunch {
    static var screen: String? { value("screen") }

    /// Any `-key value` launch argument, in debug builds only
    /// (also `-statsPeriod year`, `-statsSubject Вага`).
    static func value(_ key: String) -> String? {
        #if DEBUG
        UserDefaults.standard.string(forKey: key)
        #else
        nil
        #endif
    }
}
