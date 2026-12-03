import AppKit
import os

/// Enables the embedded Finder Sync extension without user interaction.
///
/// `pluginkit` changes the per-user extension election, the same mechanism the
/// Makefile uses. The app is unsandboxed, so it can run it directly. Only when
/// macOS refuses the election do we fall back to a one-time alert that opens
/// the Finder Extensions settings pane.
enum FinderExtensionInstaller {
    static let identifier = "com.zhaoxiaolong.FinderActions.FinderActionsExtension"
    private static let pluginkitURL = URL(fileURLWithPath: "/usr/bin/pluginkit")
    private static let logger = Logger(
        subsystem: "com.zhaoxiaolong.FinderActions",
        category: "Extension"
    )

    static func enableOnLaunch() {
        DispatchQueue.global(qos: .utility).async {
            guard !isEnabled() else { return }

            enable()
            if !isEnabled() {
                refreshLaunchServices()
                enable()
            }

            let enabled = isEnabled()
            logger.info("Finder extension enabled: \(enabled, privacy: .public)")
            guard !enabled else { return }
            DispatchQueue.main.async {
                presentFailureAlert()
            }
        }
    }

    static func openSettings() {
        let url = URL(
            string: "x-apple.systempreferences:com.apple.ExtensionsPreferences?extensionPointIdentifier=com.apple.FinderSync"
        )
        if let url {
            NSWorkspace.shared.open(url)
        }
    }

    private static func isEnabled() -> Bool {
        guard let output = run(pluginkitURL, ["-m", "-i", identifier]) else {
            return false
        }
        return output
            .split(separator: "\n")
            .contains { $0.hasPrefix("+") && $0.contains(identifier) }
    }

    private static func enable() {
        _ = run(pluginkitURL, ["-e", "use", "-i", identifier])
    }

    /// The extension can be invisible to `pluginkit` if LaunchServices has not
    /// registered the app bundle yet, for example right after installation.
    private static func refreshLaunchServices() {
        let url = URL(
            fileURLWithPath: "/System/Library/Frameworks/CoreServices.framework/Versions/A/Frameworks/LaunchServices.framework/Versions/A/Support/lsregister"
        )
        _ = run(url, ["-f", Bundle.main.bundlePath])
    }

    @discardableResult
    private static func run(_ executable: URL, _ arguments: [String]) -> String? {
        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice

        do {
            try process.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else { return nil }
            return String(data: data, encoding: .utf8)
        } catch {
            logger.error(
                "Failed to run \(executable.lastPathComponent): \(error.localizedDescription, privacy: .public)"
            )
            return nil
        }
    }

    private static func presentFailureAlert() {
        NSApp.activate(ignoringOtherApps: true)

        let alert = NSAlert()
        if Bundle.main.bundlePath.contains("/AppTranslocation/") {
            alert.messageText = "请先把 Finder Actions 移到应用程序"
            alert.informativeText = """
                Finder Actions 正在临时位置运行，macOS 无法加载访达扩展。请把应用拖进“应用程序”文件夹，再重新打开。
                """
            alert.addButton(withTitle: "好")
            alert.runModal()
            return
        }

        alert.messageText = "需要启用访达扩展"
        alert.informativeText = """
            Finder Actions 已尝试自动启用扩展，但 macOS 没有接受。请在“系统设置 > 通用 > 登录项与扩展 > 访达扩展”中打开 Finder Actions，然后重启访达。
            """
        alert.addButton(withTitle: "打开系统设置")
        alert.addButton(withTitle: "稍后")

        if alert.runModal() == .alertFirstButtonReturn {
            openSettings()
        }
    }
}
