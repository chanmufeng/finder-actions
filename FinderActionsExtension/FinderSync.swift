import Cocoa
import Darwin
import FinderSync
import UniformTypeIdentifiers

final class FinderSync: FIFinderSync {
    private static let finderIcon: NSImage = {
        let icon = NSWorkspace.shared.icon(
            forFile: "/System/Library/CoreServices/Finder.app"
        )
        icon.size = NSSize(width: 16, height: 16)
        return icon
    }()

    private static let markdownIcon: NSImage = {
        let type = UTType(filenameExtension: "md") ?? .plainText
        let icon = NSWorkspace.shared.icon(for: type)
        icon.size = NSSize(width: 16, height: 16)
        return icon
    }()

    private static let textIcon: NSImage = {
        let icon = NSWorkspace.shared.icon(for: .plainText)
        icon.size = NSSize(width: 16, height: 16)
        return icon
    }()

    private let copyPathAction = CopyPathAction()
    private let copyNameAction = CopyNameAction()
    private let openTerminalAction = OpenTerminalAction()
    private let newFileAction = NewFileAction()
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
        case .contextualMenuForContainer:
            currentMenuKind = menuKind
            let menu = NSMenu(title: "")
            menu.addItem(makeFinderActionsItem())
            menu.addItem(makeNewFileItem())
            return menu
        case .contextualMenuForItems:
            currentMenuKind = menuKind
            let menu = NSMenu(title: "")
            menu.addItem(makeFinderActionsItem())
            if selectedFolder() != nil {
                menu.addItem(makeNewFileItem())
            }
            return menu
        default:
            return nil
        }
    }

    private func makeFinderActionsItem() -> NSMenuItem {
        let item = NSMenuItem(title: MenuText.root, action: nil, keyEquivalent: "")
        item.image = Self.finderIcon
        item.submenu = makeActionSubmenu()
        return item
    }

    private func makeNewFileItem() -> NSMenuItem {
        let item = NSMenuItem(title: MenuText.newFile, action: nil, keyEquivalent: "")
        item.image = Self.finderIcon

        let submenu = NSMenu(title: MenuText.newFile)
        submenu.addItem(makeNewFileEntry(
            title: MenuText.markdown,
            image: Self.markdownIcon,
            action: #selector(newMarkdownFile)
        ))
        submenu.addItem(makeNewFileEntry(
            title: MenuText.text,
            image: Self.textIcon,
            action: #selector(newTextFile)
        ))
        item.submenu = submenu
        return item
    }

    private func makeNewFileEntry(title: String, image: NSImage, action: Selector) -> NSMenuItem {
        let entry = NSMenuItem(title: title, action: action, keyEquivalent: "")
        entry.target = self
        entry.image = image
        return entry
    }

    private func makeActionSubmenu() -> NSMenu {
        let submenu = NSMenu(title: MenuText.root)

        let copyItem = NSMenuItem(
            title: MenuText.copyPath,
            action: #selector(copyFullPath),
            keyEquivalent: ""
        )
        copyItem.target = self
        copyItem.image = Self.finderIcon
        submenu.addItem(copyItem)

        let nameItem = NSMenuItem(
            title: MenuText.copyName,
            action: #selector(copyName),
            keyEquivalent: ""
        )
        nameItem.target = self
        nameItem.image = Self.finderIcon
        submenu.addItem(nameItem)

        let terminalItem = NSMenuItem(
            title: MenuText.openInTerminal,
            action: #selector(openInTerminal),
            keyEquivalent: ""
        )
        terminalItem.target = self
        terminalItem.image = Self.finderIcon
        submenu.addItem(terminalItem)

        return submenu
    }

    @objc private func copyFullPath() {
        copyPathAction.perform(urls: contextURLs())
    }

    @objc private func copyName() {
        copyNameAction.perform(urls: contextURLs())
    }

    @objc private func openInTerminal() {
        let container = currentMenuKind == .contextualMenuForContainer
            ? FIFinderSyncController.default().targetedURL()
            : nil
        openTerminalAction.perform(urls: contextURLs(), containerDirectory: container)
    }

    @objc private func newMarkdownFile() {
        newFileAction.perform(kind: .markdown, directory: targetDirectory())
    }

    @objc private func newTextFile() {
        newFileAction.perform(kind: .text, directory: targetDirectory())
    }

    /// The folder a new file should be created in.
    private func targetDirectory() -> URL? {
        let controller = FIFinderSyncController.default()
        if currentMenuKind == .contextualMenuForContainer {
            return controller.targetedURL()
        }
        return selectedFolder() ?? controller.targetedURL()
    }

    /// The first selected folder, if any. New-file entries only appear when the
    /// user right-clicked a folder.
    private func selectedFolder() -> URL? {
        guard let selected = FIFinderSyncController.default().selectedItemURLs(),
              !selected.isEmpty else { return nil }
        return selected.first(where: { $0.hasDirectoryPath })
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
