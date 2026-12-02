import AppKit

/// Asks the unsandboxed host app to toggle hidden files. A distributed
/// notification is used instead of a URL scheme because opening a URL would
/// activate the host app and make Finder's window flicker.
struct ToggleHiddenAction {
    private static let notificationName = Notification.Name(
        "com.zhaoxiaolong.FinderActions.toggleHidden"
    )

    func perform() {
        // Sandboxed apps may only post distributed notifications when userInfo
        // is nil.
        DistributedNotificationCenter.default().postNotificationName(
            Self.notificationName,
            object: nil,
            userInfo: nil,
            deliverImmediately: true
        )
    }
}
