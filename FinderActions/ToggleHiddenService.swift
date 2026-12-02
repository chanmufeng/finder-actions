import AppKit
import ApplicationServices
import Darwin

/// Toggles Finder hidden-file visibility by posting the native ⌘⇧. shortcut,
/// which applies instantly without restarting Finder. Requires the host app to
/// be trusted for Accessibility.
enum ToggleHiddenService {
    static let toggleRequestName = Notification.Name(
        "com.zhaoxiaolong.FinderActions.toggleHidden"
    )
    static let stateRequestName = Notification.Name(
        "com.zhaoxiaolong.FinderActions.requestHiddenState"
    )
    static let stateChangedName = Notification.Name(
        "com.zhaoxiaolong.FinderActions.hiddenStateChanged"
    )

    private static let stateKey = "showingHiddenFiles"
    private static let bootKey = "hiddenStateBootTime"

    /// The ⌘⇧. shortcut state is session-only and resets at reboot, so track it
    /// per boot: keep it across app restarts, reset it when the boot changes.
    private static var isShowing: Bool {
        get {
            let defaults = UserDefaults.standard
            if defaults.string(forKey: bootKey) != bootTime() {
                let initial = UserDefaults(suiteName: "com.apple.finder")?
                    .bool(forKey: "AppleShowAllFiles") ?? false
                self.isShowing = initial
                return initial
            }
            return defaults.bool(forKey: stateKey)
        }
        set {
            let defaults = UserDefaults.standard
            defaults.set(newValue, forKey: stateKey)
            defaults.set(bootTime(), forKey: bootKey)
        }
    }

    static func toggle() {
        guard ensureAccessibilityPermission() else { return }
        guard let finder = finderApplication() else { return }

        let target = !isShowing

        if finder.isActive {
            postToggleShortcut(to: finder.processIdentifier)
            apply(target)
        } else {
            finder.activate(options: [])
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                postToggleShortcut(to: finder.processIdentifier)
                apply(target)
            }
        }
    }

    static func broadcastState() {
        postState(isShowing)
    }

    private static func apply(_ showing: Bool) {
        isShowing = showing
        postState(showing)
    }

    private static func postState(_ showing: Bool) {
        // The sandboxed extension receives this and labels its menu item.
        DistributedNotificationCenter.default().postNotificationName(
            stateChangedName,
            object: showing ? "1" : "0",
            userInfo: nil,
            deliverImmediately: true
        )
    }

    private static func bootTime() -> String {
        var value = timeval()
        var size = MemoryLayout<timeval>.stride
        var mib: [Int32] = [CTL_KERN, KERN_BOOTTIME]
        guard sysctl(&mib, UInt32(mib.count), &value, &size, nil, 0) == 0 else {
            return "unknown"
        }
        return "\(value.tv_sec)"
    }

    private static func ensureAccessibilityPermission() -> Bool {
        let options = [
            kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true
        ] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }

    private static func finderApplication() -> NSRunningApplication? {
        NSWorkspace.shared.runningApplications
            .first { $0.bundleIdentifier == "com.apple.finder" }
    }

    /// Posts the shortcut directly to Finder so it never has to steal focus,
    /// which avoids a visible window-activation flicker.
    private static func postToggleShortcut(to pid: pid_t) {
        let source = CGEventSource(stateID: .hidSystemState)
        let flags: CGEventFlags = [.maskCommand, .maskShift]

        guard let keyDown = CGEvent(
            keyboardEventSource: source, virtualKey: 47, keyDown: true
        ),
        let keyUp = CGEvent(
            keyboardEventSource: source, virtualKey: 47, keyDown: false
        ) else {
            return
        }

        keyDown.flags = flags
        keyUp.flags = flags
        keyDown.postToPid(pid)
        keyUp.postToPid(pid)
    }
}
