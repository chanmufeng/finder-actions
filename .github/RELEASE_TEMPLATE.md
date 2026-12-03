A macOS Finder Sync extension that adds a **访达动作** submenu to Finder's context menu.

### Compatibility

- macOS 14.0 (Sonoma) or later
- Universal 2: Apple Silicon (arm64) and Intel (x86_64)
- Ad-hoc signed, not notarized

### Install

1. Download `FinderActions-@VERSION@.dmg`, open it, and drag **FinderActions** to **Applications**.
2. On first launch, allow the app in **System Settings > Privacy & Security > Open Anyway**, or run:

   ```sh
   xattr -dr com.apple.quarantine /Applications/FinderActions.app
   ```

3. Launch the app. It enables the Finder extension automatically.
4. If macOS asks for login-item approval, allow Finder Actions so the menu keeps working after a restart.
5. If the extension still does not appear, click the bolt icon and choose **Enable Finder Extension…**, then restart Finder.
6. Grant Accessibility permission if you want the hidden-file toggle.

The extension is active inside your home folder only, and the hidden-file toggle is
session-only. See the [README](https://github.com/chanmufeng/finder-actions#readme) for details.
