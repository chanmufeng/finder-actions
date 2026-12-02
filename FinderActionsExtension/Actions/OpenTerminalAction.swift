import AppKit
import os

struct OpenTerminalAction {
    private static let terminalURL = URL(
        fileURLWithPath: "/System/Applications/Utilities/Terminal.app"
    )
    private let logger = Logger(
        subsystem: "com.zhaoxiaolong.FinderActions",
        category: "OpenTerminal"
    )

    /// `containerDirectory` is the current folder when the user right-clicked empty
    /// space. Otherwise the first selected item decides: a folder opens itself, a
    /// file opens its parent.
    func perform(urls: [URL], containerDirectory: URL? = nil) {
        guard let directory = containerDirectory ?? resolveDirectory(for: urls.first) else {
            logger.error("No directory to open")
            return
        }
        open(directory)
    }

    private func open(_ directory: URL) {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.arguments = [directory.path]
        NSWorkspace.shared.openApplication(
            at: Self.terminalURL,
            configuration: configuration
        ) { _, error in
            if let error {
                logger.error(
                    "Failed to open Terminal: \(error.localizedDescription, privacy: .public)"
                )
            }
        }
    }

    private func resolveDirectory(for url: URL?) -> URL? {
        guard let url else { return nil }

        if let values = try? url.resourceValues(forKeys: [.isDirectoryKey]),
           let isDirectory = values.isDirectory {
            return isDirectory ? url : url.deletingLastPathComponent()
        }
        return url.hasDirectoryPath ? url : url.deletingLastPathComponent()
    }
}
