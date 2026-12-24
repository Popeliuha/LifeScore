import SwiftUI
import UserNotifications

/// Which tab is open. Shared so a tapped notification can switch tabs,
/// even when it launched the app before any view existed.
@Observable
final class AppRouter {
    enum Tab: Hashable {
        case profile
        case checklist
        case stats
        case settings
    }

    static let shared = AppRouter()

    var selectedTab: Tab

    private init() {
        selectedTab = switch DebugLaunch.screen {
        case nil, "profile", "profile-bottom": .profile
        case "stats": .stats
        case "settings", "settings-bottom", "habits": .settings
        default: .checklist
        }
    }
}

/// Receives taps on notifications: the daily reminder opens the checklist.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        if response.notification.request.identifier == Reminder.identifier {
            DispatchQueue.main.async {
                AppRouter.shared.selectedTab = .checklist
            }
        }
        completionHandler()
    }
}
