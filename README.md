# Finder Actions

A macOS Finder Sync extension that adds a "访达动作" (Finder Actions) menu to the
Finder context menu.

## Features

- **拷贝完整路径** — copy the absolute path(s) of the selected item(s) to the clipboard.
- **拷贝名称** — copy the name(s) of the selected item(s) to the clipboard.
- **在终端打开** — open Terminal at the selected folder, or at the parent folder of a
  selected file.
- **新建文件** — create an empty Markdown (`.md`) or text (`.txt`) file. Appears when
  right-clicking empty space or a folder; the file is named `未命名.md` / `未命名.txt`
  and gets a numeric suffix on collision.
- **显示隐藏文件 / 不显示隐藏文件** — toggle Finder's hidden-file visibility instantly
  via the native ⌘⇧. shortcut, without restarting Finder. The label reflects the
  current state. Requires Accessibility permission (see below).
- Works both on selected items and on the empty area of a Finder window.

The extension is sandboxed and cannot write files itself, so the new-file action
asks the (unsandboxed) host app to create the file through a `finder-actions://`
URL scheme.

## Requirements

- macOS 14 or later
- Xcode (for building)
- [XcodeGen](https://github.com/yonaskolb/XcodeGen): `brew install xcodegen`

## Build and install

```sh
make install
```

This generates the Xcode project, builds a Release app, copies it to
`~/Applications/FinderActions.app`, and launches it.

During development, use `make reload` to rebuild, reinstall, re-enable the
extension, and restart Finder.

The app icon is rendered by `scripts/render-app-icon.swift` into an asset
catalog; regenerate it with `make app-icon`.

## Package as DMG

```sh
make dmg
```

Creates `dist/FinderActions-<version>.dmg` containing the app and an Applications
shortcut for drag-and-drop installation. The app is signed with a local identity
if available (see above) and is not notarized: on another Mac, right-click the
app and choose Open the first time.

## Enable the extension

The extension must be enabled once:

```sh
make enable
```

Or open the app's menu bar icon and choose "Enable Finder Extension…", then tick
the checkbox under System Settings > General > Login Items & Extensions >
Finder Extensions.

## Accessibility permission

The hidden-file toggle posts the system ⌘⇧. shortcut, so the host app needs
Accessibility permission. Open the menu bar icon and choose
"Grant Accessibility Permission…", then enable FinderActions under
System Settings > Privacy & Security > Accessibility.

Accessibility grants are tied to the app's code signature, and ad-hoc signed
builds change signature on every rebuild. To keep the grant across rebuilds,
create a stable local signing identity once:

```sh
make signing-cert
make install
```

The Makefile signs with "Finder Actions Local Signing" when it exists and falls
back to ad-hoc otherwise. The shortcut is global and session-only: it resets
after a reboot.

## Usage

Right-click any file or folder (or empty space in a Finder window) inside your home
directory, then choose **访达动作** → **拷贝完整路径** / **拷贝名称** / **在终端打开** /
**显示隐藏文件**.

The extension only activates inside your home directory. To widen the scope, change
`directoryURLs` in `FinderActionsExtension/FinderSync.swift` (for example, to the
root URL to cover every folder).

## Uninstall

```sh
make reset
rm -rf ~/Applications/FinderActions.app
```
