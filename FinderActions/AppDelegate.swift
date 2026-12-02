import AppKit
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusBarController: StatusBarController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusBarController = StatusBarController()
        registerLoginItem()
    }

    private func registerLoginItem() {
        // Best effort. Ad-hoc signed builds may be rejected; ignore so launch never fails.
        try? SMAppService.mainApp.register()
    }
}
