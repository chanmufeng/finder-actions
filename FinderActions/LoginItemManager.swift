import AppKit
import os
import ServiceManagement

/// Registers the menu bar app as a login item. macOS may require the user to
/// approve it; in that case we show a single alert per app version instead of
/// failing silently, because the Finder extension hides its menu while the app
/// is not running.
enum LoginItemManager {
    private static let logger = Logger(
        subsystem: "com.zhaoxiaolong.FinderActions",
        category: "LoginItem"
    )
    private static let promptVersionKey = "loginItemPromptVersion"

    static func registerIfNeeded() {
        let service = SMAppService.mainApp

        switch service.status {
        case .enabled:
            return
        case .requiresApproval:
            promptForApprovalIfNeeded()
        case .notRegistered, .notFound:
            do {
                try service.register()
                if service.status == .requiresApproval {
                    promptForApprovalIfNeeded()
                }
            } catch {
                // Ad-hoc signed builds may be rejected. Do not nag: the app can
                // still be launched manually from Applications.
                logger.error(
                    "Failed to register login item: \(error.localizedDescription, privacy: .public)"
                )
            }
        @unknown default:
            break
        }
    }

    private static func promptForApprovalIfNeeded() {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
            ?? "unknown"
        let defaults = UserDefaults.standard
        guard defaults.string(forKey: promptVersionKey) != version else { return }
        defaults.set(version, forKey: promptVersionKey)

        DispatchQueue.main.async {
            NSApp.activate(ignoringOtherApps: true)

            let alert = NSAlert()
            alert.messageText = "允许 Finder Actions 开机启动"
            alert.informativeText = """
                访达右键菜单依赖菜单栏应用保持运行。请在“系统设置 > 通用 > 登录项与扩展”中允许 Finder Actions，否则重启后菜单会消失。
                """
            alert.addButton(withTitle: "打开登录项设置")
            alert.addButton(withTitle: "稍后")

            if alert.runModal() == .alertFirstButtonReturn {
                openSettings()
            }
        }
    }

    private static func openSettings() {
        let url = URL(
            string: "x-apple.systempreferences:com.apple.LoginItems-Settings.extension"
        )
        if let url {
            NSWorkspace.shared.open(url)
        }
    }
}
