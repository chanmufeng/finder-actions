import AppKit

struct CopyNameAction {
    func perform(urls: [URL]) {
        guard !urls.isEmpty else { return }

        let text = urls.map(\.lastPathComponent).joined(separator: "\n")
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }
}
