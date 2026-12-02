import AppKit
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusBarController: StatusBarController?
    private var toggleObserver: NSObjectProtocol?
    private var stateObserver: NSObjectProtocol?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusBarController = StatusBarController()
        registerLoginItem()
        observeToggleRequests()
    }

    private func observeToggleRequests() {
        let center = DistributedNotificationCenter.default()

        toggleObserver = center.addObserver(
            forName: ToggleHiddenService.toggleRequestName,
            object: nil,
            queue: .main
        ) { _ in
            ToggleHiddenService.toggle()
        }

        stateObserver = center.addObserver(
            forName: ToggleHiddenService.stateRequestName,
            object: nil,
            queue: .main
        ) { _ in
            ToggleHiddenService.broadcastState()
        }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            NewFileService.handle(url: url)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        let center = DistributedNotificationCenter.default()
        if let toggleObserver {
            center.removeObserver(toggleObserver)
        }
        if let stateObserver {
            center.removeObserver(stateObserver)
        }
    }

    private func registerLoginItem() {
        // Best effort. Ad-hoc signed builds may be rejected; ignore so launch never fails.
        try? SMAppService.mainApp.register()
    }
}
