import AppKit

/// Caches Finder's hidden-file visibility, which the host app broadcasts over
/// distributed notifications. Used to choose the menu item's title.
enum HiddenFilesState {
    private static let stateChangedName = Notification.Name(
        "com.zhaoxiaolong.FinderActions.hiddenStateChanged"
    )
    private static let stateRequestName = Notification.Name(
        "com.zhaoxiaolong.FinderActions.requestHiddenState"
    )

    private static var showing = false
    private static var hasState = false
    private static var observer: NSObjectProtocol?
    private static var retries = 0

    static var isShowing: Bool {
        showing
    }

    static func start() {
        guard observer == nil else { return }
        observer = DistributedNotificationCenter.default().addObserver(
            forName: stateChangedName,
            object: nil,
            queue: .main
        ) { notification in
            guard let value = notification.object as? String else { return }
            showing = (value == "1")
            hasState = true
        }

        // Never post on the menu-building path; distributed notifications are
        // expensive and would delay Finder's context menu.
        DispatchQueue.main.async {
            requestState()
            scheduleRetry()
        }
    }

    private static func scheduleRetry() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            guard !hasState, retries < 10 else { return }
            retries += 1
            requestState()
            scheduleRetry()
        }
    }

    private static func requestState() {
        DistributedNotificationCenter.default().postNotificationName(
            stateRequestName,
            object: nil,
            userInfo: nil,
            deliverImmediately: true
        )
    }
}
