import AppKit

/// Creates empty files on behalf of the sandboxed Finder extension, which cannot
/// write into Finder folders itself.
enum NewFileService {
    enum Kind: String {
        case markdown = "md"
        case text = "txt"
    }

    static func handle(url: URL) {
        guard url.scheme == "finder-actions",
              url.host == "new-file",
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let directory = directory(from: components),
              let kind = kind(from: components) else { return }

        guard let fileURL = createFile(in: directory, kind: kind) else { return }
        NSWorkspace.shared.activateFileViewerSelecting([fileURL])
    }

    private static func directory(from components: URLComponents) -> URL? {
        guard let path = value(of: "dir", in: components) else { return nil }

        let url = URL(fileURLWithPath: path)
        guard isInsideHome(url) else { return nil }

        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory),
              isDirectory.boolValue else { return nil }
        return url
    }

    private static func kind(from components: URLComponents) -> Kind? {
        guard let raw = value(of: "ext", in: components) else { return nil }
        return Kind(rawValue: raw)
    }

    private static func value(of name: String, in components: URLComponents) -> String? {
        components.queryItems?.first(where: { $0.name == name })?.value
    }

    private static func isInsideHome(_ url: URL) -> Bool {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return url.path == home || url.path.hasPrefix(home + "/")
    }

    private static func createFile(in directory: URL, kind: Kind) -> URL? {
        let baseName = "未命名"
        for index in 1...999 {
            let fileName = index == 1
                ? "\(baseName).\(kind.rawValue)"
                : "\(baseName) \(index).\(kind.rawValue)"
            let url = directory.appendingPathComponent(fileName)
            guard !FileManager.default.fileExists(atPath: url.path) else { continue }
            guard FileManager.default.createFile(atPath: url.path, contents: Data()) else {
                return nil
            }
            return url
        }
        return nil
    }
}
