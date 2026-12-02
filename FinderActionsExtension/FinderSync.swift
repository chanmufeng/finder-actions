import Cocoa
import Darwin
import FinderSync
import UniformTypeIdentifiers

final class FinderSync: FIFinderSync {
    private static let finderIcon = menuIcon(
        from: NSWorkspace.shared.icon(forFile: "/System/Library/CoreServices/Finder.app")
    )

    private static let markdownIcon = menuIcon(
        from: NSWorkspace.shared.icon(for: UTType(filenameExtension: "md") ?? .plainText)
    )

    private static let textIcon = menuIcon(
        from: NSWorkspace.shared.icon(for: .plainText)
    )

    /// Keeps a single 16x16 bitmap representation. Passing the system icon as-is
    /// makes Finder serialize every large representation over XPC on each menu
    /// build, which noticeably delays the menu.
    private static func menuIcon(from source: NSImage) -> NSImage {
        let size = NSSize(width: 16, height: 16)
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: 16,
            pixelsHigh: 16,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else {
            return source
        }

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        source.draw(in: NSRect(origin: .zero, size: size))
        NSGraphicsContext.restoreGraphicsState()

        let image = NSImage(size: size)
        image.addRepresentation(rep)
        return image
    }

    private static let hostBundleIdentifier = "com.zhaoxiaolong.FinderActions"

    /// Finder hosts the extension independently of the menu bar app. Hide the
    /// menu while the app is not running so quitting it removes the items.
    private static var isHostRunning: Bool {
        !NSRunningApplication.runningApplications(
            withBundleIdentifier: hostBundleIdentifier
        ).isEmpty
    }

    private let copyPathAction = CopyPathAction()
    private let copyNameAction = CopyNameAction()
    private let openTerminalAction = OpenTerminalAction()
    private let toggleHiddenAction = ToggleHiddenAction()
    private let newFileAction = NewFileAction()
    private var currentMenuKind: FIMenuKind = .contextualMenuForItems

    override init() {
        super.init()
        // Without registered directories, menu(for:) is never called.
        // Inside the sandbox, FileManager.homeDirectoryForCurrentUser points at the
        // container, so read the real home from the passwd entry instead.
        FIFinderSyncController.default().directoryURLs = [Self.realHomeDirectory()]
        HiddenFilesState.start()
    }

    private static func realHomeDirectory() -> URL {
        if let entry = getpwuid(getuid()),
           let rawPath = entry.pointee.pw_dir {
            return URL(fileURLWithPath: String(cString: rawPath))
        }
        return URL(fileURLWithPath: "/Users/\(NSUserName())")
    }

    override func menu(for menuKind: FIMenuKind) -> NSMenu? {
        guard Self.isHostRunning else { return nil }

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

        let hiddenItem = NSMenuItem(
            title: HiddenFilesState.isShowing ? MenuText.hideHidden : MenuText.showHidden,
            action: #selector(toggleHiddenFiles),
            keyEquivalent: ""
        )
        hiddenItem.target = self
        hiddenItem.image = Self.finderIcon
        submenu.addItem(hiddenItem)

        return submenu
    }

    @objc private func copyFullPath() {
        copyPathAction.perform(urls: contextURLs())
    }

    @objc private func copyName() {
        copyNameAction.perform(urls: contextURLs())
    }

    @objc private func toggleHiddenFiles() {
        toggleHiddenAction.perform()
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
