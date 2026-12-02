import Cocoa
import Darwin
import FinderSync

final class FinderSync: FIFinderSync {
    private let copyPathAction = CopyPathAction()
    private let openTerminalAction = OpenTerminalAction()
    private var currentMenuKind: FIMenuKind = .contextualMenuForItems

    override init() {
        super.init()
        // Without registered directories, menu(for:) is never called.
        // Inside the sandbox, FileManager.homeDirectoryForCurrentUser points at the
        // container, so read the real home from the passwd entry instead.
        FIFinderSyncController.default().directoryURLs = [Self.realHomeDirectory()]
    }

    private static func realHomeDirectory() -> URL {
        if let entry = getpwuid(getuid()),
           let rawPath = entry.pointee.pw_dir {
            return URL(fileURLWithPath: String(cString: rawPath))
        }
        return URL(fileURLWithPath: "/Users/\(NSUserName())")
    }

    override func menu(for menuKind: FIMenuKind) -> NSMenu? {
        switch menuKind {
        case .contextualMenuForItems, .contextualMenuForContainer:
            currentMenuKind = menuKind
            return makeRootMenu()
        default:
            return nil
        }
    }

    private func makeRootMenu() -> NSMenu {
        let menu = NSMenu(title: "")
        let rootItem = NSMenuItem(title: MenuText.root, action: nil, keyEquivalent: "")
        rootItem.image = NSImage(systemSymbolName: "command", accessibilityDescription: MenuText.root)
        rootItem.submenu = makeActionSubmenu()
        menu.addItem(rootItem)
        return menu
    }

    private func makeActionSubmenu() -> NSMenu {
        let submenu = NSMenu(title: MenuText.root)

        let copyItem = NSMenuItem(
            title: MenuText.copyPath,
            action: #selector(copyFullPath),
            keyEquivalent: ""
        )
        copyItem.target = self
        submenu.addItem(copyItem)

        let terminalItem = NSMenuItem(
            title: MenuText.openInTerminal,
            action: #selector(openInTerminal),
            keyEquivalent: ""
        )
        terminalItem.target = self
        submenu.addItem(terminalItem)

        return submenu
    }

    @objc private func copyFullPath() {
        copyPathAction.perform(urls: contextURLs())
    }

    @objc private func openInTerminal() {
        let container = currentMenuKind == .contextualMenuForContainer
            ? FIFinderSyncController.default().targetedURL()
            : nil
        openTerminalAction.perform(urls: contextURLs(), containerDirectory: container)
    }

    /// Selected items when right-clicking a selection, otherwise the current folder.
    private func contextURLs() -> [URL] {
        let controller = FIFinderSyncController.default()
        if let selected = controller.selectedItemURLs(), !selected.isEmpty {
            return selected
        }
        if let targeted = controller.targetedURL() {
            return [targeted]
        }
        return []
    }
}
