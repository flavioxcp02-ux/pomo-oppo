import SwiftUI
import UserNotifications

struct PomoOppoApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @ObservedObject private var engine = TimerEngine.shared

    var body: some Scene {
        MenuBarExtra {
            ThemedRoot(engine: engine) { PopoverView(engine: engine) }
        } label: {
            MenuBarLabel(engine: engine)
        }
        .menuBarExtraStyle(.window)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)  // no Dock icon: lives in the menu bar
        Notifier.setUp()
    }

    func applicationWillTerminate(_ notification: Notification) {
        TimerEngine.shared.saveToday()
    }
}

/// System notifications. These only work when running as a real .app bundle (see build.sh).
enum Notifier {
    static var isBundledApp: Bool { Bundle.main.bundleURL.pathExtension == "app" }

    private final class Delegate: NSObject, UNUserNotificationCenterDelegate {
        func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
            completionHandler([.banner, .sound])
        }
    }

    private static let delegate = Delegate()

    static func setUp() {
        guard isBundledApp else { return }
        let center = UNUserNotificationCenter.current()
        center.delegate = delegate
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    static func send(title: String, body: String) {
        guard isBundledApp else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}
