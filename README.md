<p align="center">
  <img src="FinderActions/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="128" alt="Finder Actions app icon">
</p>

<h1 align="center">Finder Actions</h1>

<p align="center">
  English | <a href="README.zh-CN.md">简体中文</a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14.0%2B-blue" alt="macOS 14.0+">
  <img src="https://img.shields.io/badge/Universal%202-arm64%20%7C%20x86__64-lightgrey" alt="Universal 2">
  <img src="https://img.shields.io/badge/License-MIT-yellow.svg" alt="MIT License">
</p>

Finder Actions is a lightweight macOS menu bar app with a Finder Sync extension. It
adds a **访达动作 (Finder Actions)** submenu to the Finder context menu so you can copy
paths and names, open Terminal in the current folder, create Markdown/TXT files, and
toggle hidden files without leaving Finder.

The menu labels are in Chinese by design.

## Compatibility

| | |
| --- | --- |
| Supported macOS | macOS 14.0 (Sonoma) or later |
| CPU | Universal 2: Apple Silicon (arm64) and Intel (x86_64) |
| Minimum deployment target | macOS 14.0 for both slices |
| Signature | Ad-hoc signed, not notarized |
| Runtime tested on | macOS 27.2.1, Apple Silicon |

The release DMG is a Universal 2 binary: the same download runs natively on Apple
Silicon and Intel Macs. It has been run on Apple Silicon; the Intel slice is included
and builds cleanly, but has not been tested on Intel hardware.

## Download and install

1. Open the [latest release](../../releases/latest) and download
   `FinderActions-1.0.0.dmg`.
2. Open the DMG and drag **FinderActions** into **Applications**.
3. Launch it from Applications. The app has no Dock icon; look for the bolt icon in
   the menu bar.
4. Finder Actions enables the Finder extension automatically on launch.
5. Grant Accessibility permission only if you want the hidden-file toggle.

### First launch and Gatekeeper

The app is ad-hoc signed and not notarized, so macOS blocks the first launch. Choose
one of these:

- **Recommended:** double-click the app, dismiss the warning, then open
  **System Settings > Privacy & Security**, scroll down and click **Open Anyway**.
- Or right-click the app in Finder and choose **Open**, then confirm **Open**.
- Or remove the quarantine flag in Terminal:

  ```sh
  xattr -dr com.apple.quarantine /Applications/FinderActions.app
  open /Applications/FinderActions.app
  ```

You only need to do this once per download. See
[Troubleshooting](#troubleshooting) if macOS says the app is damaged.

## Features

All actions appear under the **访达动作** submenu in Finder's context menu, both when
right-clicking selected items and when right-clicking empty space in a Finder window.

| Menu item | What it does |
| --- | --- |
| **拷贝完整路径** | Copies the absolute path of every selected item, one per line. |
| **拷贝名称** | Copies the name of every selected item, one per line. |
| **在终端打开** | Opens Terminal at the selected folder. For a selected file, opens its parent folder. |
| **显示隐藏文件 / 不显示隐藏文件** | Toggles Finder's hidden-file visibility. The label reflects the current state. Requires Accessibility permission. |
| **新建文件 > MD / TXT** | Creates an empty `未命名.md` or `未命名.txt` in the current folder or the right-clicked folder. On a name collision it appends a number (`未命名 2.md`). |

Details:

- `新建文件` appears when right-clicking empty space or a folder, not when
  right-clicking a file.
- The hidden-file toggle posts Finder's native `Command-Shift-.` shortcut, so it
  applies instantly without restarting Finder. The state is session-only and resets
  after a reboot.
- The extension activates only inside your home directory. See
  [Widening the scope](#widening-the-scope).

## Enable the Finder extension

Finder Actions enables its Finder extension automatically on launch; no manual setup
is needed. If macOS refuses the automatic enablement:

1. Click the bolt icon in the menu bar and choose **Enable Finder Extension…**.
2. Turn on **Finder Actions** in the Finder Extensions list.
3. If the menu still does not appear, restart Finder:

   ```sh
   killall Finder
   ```

macOS may also ask you to allow Finder Actions to start at login. Approve it in
**System Settings > General > Login Items & Extensions**, otherwise the menu bar app
will not be running after a restart and the menu items will not appear.

## Accessibility permission

The hidden-file toggle needs the host app to post the `Command-Shift-.` shortcut, so
Finder Actions must be trusted for Accessibility:

1. Click the bolt icon and choose **Grant Accessibility Permission…**.
2. Enable **FinderActions** under **System Settings > Privacy & Security >
   Accessibility**.

macOS ties this grant to the app's code signature. If you rebuild the app yourself
with a different signature, grant it again. For stable local development, create a
local signing certificate once with `make signing-cert` before installing.

## Usage

Right-click a file, a folder, or empty space inside your home directory, then choose
one of the items above. Multi-selection is supported for the copy actions; entries are
joined with newlines.

Quitting Finder Actions from the menu bar removes these context-menu items. Launch the
app again to restore them.

### Widening the scope

To use Finder Actions outside your home directory, change `directoryURLs` in
`FinderActionsExtension/FinderSync.swift` and rebuild. For example:

```swift
FIFinderSyncController.default().directoryURLs = [URL(fileURLWithPath: "/")]
```

The new-file helper deliberately refuses directories outside the current user's home
folder, so widening the menu scope does not silently widen file-write access.

## Build from source

Requirements:

- macOS 14 or later
- Xcode 15 or later (tested with Xcode 27.0)
- [XcodeGen](https://github.com/yonaskolb/XcodeGen): `brew install xcodegen`

Clone the repository, then run:

```sh
cd finder-actions
make install
```

`make install` generates the Xcode project, builds a Release app, copies it to
`~/Applications/FinderActions.app`, and launches it.

Useful targets:

| Target | Description |
| --- | --- |
| `make generate` | Regenerate `FinderActions.xcodeproj` from `project.yml`. |
| `make build` | Build a universal (arm64 + x86_64) Release app. |
| `make install` | Build, install to `~/Applications`, and launch. |
| `make enable` | Enable the Finder extension with `pluginkit`. |
| `make reload` | Rebuild, reinstall, re-enable, and restart Finder. |
| `make signing-cert` | Create a local code-signing identity for stable Accessibility grants. |
| `make app-icon` | Regenerate the app icon asset catalog. |
| `make reset` | Disable the extension and restart Finder. |
| `make clean` | Remove build output, the DMG, and the generated Xcode project. |

## Project layout

```
FinderActions/             Menu bar host app (unsandboxed)
FinderActionsExtension/    Finder Sync extension (sandboxed) and actions
scripts/                   Icon renderer and local signing certificate helper
project.yml                XcodeGen project specification
Makefile                   Build and install targets
```

How it works:

- The **Finder Sync extension** is sandboxed and renders the context-menu items. It
  cannot write to Finder folders on its own.
- The **host app** is unsandboxed. The extension asks it to create files through the
  `finder-actions://new-file` URL scheme, and to toggle hidden files via a distributed
  notification. The host posts Finder's native shortcut with `CGEvent`.

## Troubleshooting

| Problem | Fix |
| --- | --- |
| No **访达动作** item in the context menu | Make sure Finder Actions is running (bolt icon in the menu bar), then run `killall Finder`; the extension only works inside your home folder. |
| Extension stays disabled after launch | Use the bolt icon > **Enable Finder Extension…**, turn on Finder Actions, and restart Finder. |
| Menu items disappear after a restart | Approve Finder Actions in **System Settings > General > Login Items & Extensions**, or launch the app again. |
| "Cannot be opened because the developer cannot be verified" | Use the Gatekeeper steps in [First launch](#first-launch-and-gatekeeper). |
| "FinderActions is damaged and can't be opened" | This is quarantine, not corruption. Run `xattr -dr com.apple.quarantine /Applications/FinderActions.app` and open the app again. |
| Hidden-file toggle does nothing | Grant Accessibility permission to **FinderActions** (not the extension), and make sure Finder is running. |
| Accessibility checkbox keeps resetting | The app was rebuilt with a new signature. Reinstall the release, or use `make signing-cert` for local builds. |
| `新建文件` is missing | It only appears for empty space or a folder, not for a file selection. |
| Creating a file fails | The target must be inside your home folder and writable. |
| The first context menu is slow | Finder loads the extension on first use; subsequent menus are fast. |

### Notes

- Finder Actions asks macOS to start at login so the menu keeps working after a
  restart. If macOS prompts for approval, allow it in **System Settings > General >
  Login Items & Extensions**.
- The app contains no networking code, collects no telemetry, and only reads the
  Finder selection you invoke it on.

## Uninstall

```sh
pluginkit -e ignore -i com.zhaoxiaolong.FinderActions.FinderActionsExtension
killall Finder
rm -rf /Applications/FinderActions.app ~/Applications/FinderActions.app
```

Then remove FinderActions from **System Settings > General > Login Items** if it is
still listed. If you installed from source, `make reset` also disables the extension.

## License

[MIT](LICENSE)
