import AppKit

/// Asks the unsandboxed host app to create the file. A Finder Sync extension
/// cannot write into Finder folders itself: the sandbox only grants access to
/// user-selected items, and Finder's selection does not count.
struct NewFileAction {
    enum Kind: String {
        case markdown = "md"
        case text = "txt"
    }

    func perform(kind: Kind, directory: URL?) {
        guard let directory else { return }

        var components = URLComponents()
        components.scheme = "finder-actions"
        components.host = "new-file"
        components.queryItems = [
            URLQueryItem(name: "dir", value: directory.path),
            URLQueryItem(name: "ext", value: kind.rawValue)
        ]
        guard let url = components.url else { return }
        NSWorkspace.shared.open(url)
    }
}
