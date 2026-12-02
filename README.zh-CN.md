<p align="center">
  <img src="FinderActions/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="128" alt="Finder Actions 应用图标">
</p>

<h1 align="center">Finder Actions</h1>

<p align="center">
  <a href="README.md">English</a> | 简体中文
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14.0%2B-blue" alt="macOS 14.0+">
  <img src="https://img.shields.io/badge/Universal%202-arm64%20%7C%20x86__64-lightgrey" alt="Universal 2">
  <img src="https://img.shields.io/badge/License-MIT-yellow.svg" alt="MIT License">
</p>

Finder Actions 是一个轻量的 macOS 菜单栏应用，内含 Finder 同步扩展。它会在访达右键
菜单中加入 **访达动作** 子菜单，让你不离开访达就能拷贝路径和名称、在当前目录打开终端、
新建 Markdown/TXT 文件，以及切换隐藏文件显示。

## 兼容性

| | |
| --- | --- |
| 支持的系统 | macOS 14.0 (Sonoma) 及以上 |
| 处理器 | Universal 2：原生支持 Apple Silicon (arm64) 与 Intel (x86_64) |
| 最低部署版本 | 两个架构切片均为 macOS 14.0 |
| 签名方式 | Ad-hoc 签名，未公证 |
| 实际运行验证 | macOS 27.2.1，Apple Silicon |

发布版 DMG 是 Universal 2 二进制：同一份安装包在 Apple Silicon 与 Intel Mac 上都能
原生运行。目前已在 Apple Silicon 上实际运行验证；Intel 切片已随包提供且编译通过，
但尚未在 Intel 真机上运行测试。

## 下载与安装

1. 打开 [最新 Release](../../releases/latest)，下载 `FinderActions-1.0.0.dmg`。
2. 打开 DMG，将 **FinderActions** 拖入 **应用程序** 文件夹。
3. 从“应用程序”启动。应用没有 Dock 图标，请查看菜单栏中的闪电图标。
4. 启用访达扩展（见下文）。
5. 如需切换隐藏文件，再授予辅助功能权限。

### 首次启动与 Gatekeeper

应用为 ad-hoc 签名且未公证，因此 macOS 会拦截首次启动。任选一种方式放行：

- **推荐：** 双击应用并关闭警告，然后打开 **系统设置 > 隐私与安全性**，向下滚动并
  点击 **仍要打开**。
- 或者在访达中右键点击应用，选择 **打开**，再确认 **打开**。
- 或者在终端中移除隔离标记：

  ```sh
  xattr -dr com.apple.quarantine /Applications/FinderActions.app
  open /Applications/FinderActions.app
  ```

每份下载只需处理一次。若系统提示应用“已损坏”，请见
[常见问题](#常见问题)。

## 功能

所有动作都在访达右键菜单的 **访达动作** 子菜单中，选中文件后右键、或在访达窗口空白处
右键都会出现。

| 菜单项 | 作用 |
| --- | --- |
| **拷贝完整路径** | 拷贝所有选中项的绝对路径，每行一个。 |
| **拷贝名称** | 拷贝所有选中项的名称，每行一个。 |
| **在终端打开** | 在选中的文件夹中打开终端；若选中的是文件，则打开其所在文件夹。 |
| **显示隐藏文件 / 不显示隐藏文件** | 切换访达的隐藏文件显示状态，菜单标题会反映当前状态。需要辅助功能权限。 |
| **新建文件 > MD / TXT** | 在当前文件夹或右键点击的文件夹中创建空的 `未命名.md` / `未命名.txt`。重名时自动追加序号（`未命名 2.md`）。 |

说明：

- `新建文件` 只在右键点击空白处或文件夹时出现，右键点击文件时不出现。
- 隐藏文件切换会向访达发送原生的 `Command-Shift-.` 快捷键，立即生效，无需重启访达。
  该状态仅在当前登录会话有效，重启后恢复。
- 扩展只在用户主目录内生效。如需扩大范围，见 [扩大生效范围](#扩大生效范围)。

## 启用访达扩展

1. 点击菜单栏闪电图标，选择 **Enable Finder Extension…**。
2. 在访达扩展列表中打开 **Finder Actions**。
3. 若菜单仍未出现，重启访达：

   ```sh
   killall Finder
   ```

也可以在 **系统设置 > 通用 > 登录项与扩展 > 访达扩展** 中手动开启。

## 辅助功能权限

隐藏文件切换需要宿主应用发送 `Command-Shift-.` 快捷键，因此 Finder Actions 必须获得
辅助功能权限：

1. 点击闪电图标，选择 **Grant Accessibility Permission…**。
2. 在 **系统设置 > 隐私与安全性 > 辅助功能** 中启用 **FinderActions**。

macOS 将该权限与应用签名绑定。如果你自行重新构建导致签名变化，需要重新授权。开发时
可先执行 `make signing-cert` 创建稳定的本地签名证书再安装。

## 使用方式

在主目录内右键点击文件、文件夹或空白处，然后选择上述菜单项。拷贝类动作支持多选，
多个条目之间用换行分隔。

### 扩大生效范围

如需在主目录之外使用，修改 `FinderActionsExtension/FinderSync.swift` 中的
`directoryURLs` 并重新构建，例如：

```swift
FIFinderSyncController.default().directoryURLs = [URL(fileURLWithPath: "/")]
```

新建文件服务会有意拒绝当前用户主目录之外的路径，因此扩大菜单范围不会顺带扩大写文件
权限。

## 从源码构建

环境要求：

- macOS 14 或更高版本
- Xcode 15 或更高版本（已在 Xcode 27.0 上验证）
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)：`brew install xcodegen`

克隆仓库后执行：

```sh
cd finder-actions
make install
```

`make install` 会生成 Xcode 工程、构建 Release 版本、复制到
`~/Applications/FinderActions.app` 并启动。

常用目标：

| 目标 | 说明 |
| --- | --- |
| `make generate` | 根据 `project.yml` 重新生成 `FinderActions.xcodeproj`。 |
| `make build` | 构建 Universal（arm64 + x86_64）Release 应用。 |
| `make install` | 构建、安装到 `~/Applications` 并启动。 |
| `make enable` | 使用 `pluginkit` 启用访达扩展。 |
| `make reload` | 重新构建、安装、启用扩展并重启访达。 |
| `make signing-cert` | 创建本地签名证书，避免每次重建后辅助功能授权失效。 |
| `make app-icon` | 重新生成应用图标资源。 |
| `make dmg` | 打包 `dist/FinderActions-<version>.dmg`。 |
| `make release` | 构建用于分发的 DMG：Universal 二进制 + ad-hoc 签名。 |
| `make reset` | 停用扩展并重启访达。 |
| `make clean` | 删除构建产物、DMG 和生成的 Xcode 工程。 |

## 打包发布

```sh
make release
```

产物为 `dist/FinderActions-1.0.0.dmg`，内含应用和支持拖拽安装的“应用程序”快捷方式。
`make release` 强制使用 ad-hoc 签名，不依赖任何本机签名身份。该 DMG 未经过公证。

单独执行 `make dmg` 时，如果本机存在 “Finder Actions Local Signing” 证书会优先使用，
便于开发调试，但不适合对外分发。

## 项目结构

```
FinderActions/             菜单栏宿主应用（非沙盒）
FinderActionsExtension/    访达同步扩展（沙盒）及各项动作
scripts/                   图标渲染与本地签名证书脚本
project.yml                XcodeGen 工程描述
Makefile                   构建、安装与打包目标
```

实现方式：

- **访达同步扩展**运行在沙盒中，负责渲染右键菜单。它本身不能写入访达目录。
- **宿主应用**不受沙盒限制。扩展通过 `finder-actions://new-file` URL Scheme 请求宿主
  创建文件，并通过分布式通知请求切换隐藏文件。宿主使用 `CGEvent` 向访达发送原生快捷键。

## 常见问题

| 问题 | 解决方法 |
| --- | --- |
| 右键菜单里没有 **访达动作** | 确认扩展已启用；执行 `killall Finder`；确认当前位于主目录内。 |
| 提示“无法打开，因为无法验证开发者” | 按 [首次启动](#首次启动与-gatekeeper) 中的方式放行。 |
| 提示“FinderActions 已损坏，无法打开” | 这是隔离标记，不是文件损坏。执行 `xattr -dr com.apple.quarantine /Applications/FinderActions.app` 后重新打开。 |
| 隐藏文件切换无效 | 给 **FinderActions**（不是扩展）授予辅助功能权限，并确认访达正在运行。 |
| 辅助功能勾选后总是自动取消 | 应用因重新构建而签名变化。请重新安装正式发布版，或本地开发时使用 `make signing-cert`。 |
| 看不到 `新建文件` | 该菜单仅在右键空白处或文件夹时出现，选中文件时不出现。 |
| 新建文件失败 | 目标目录必须位于主目录内且可写。 |
| 第一次右键菜单较慢 | 访达首次加载扩展需要时间，之后会恢复正常。 |

### 补充说明

- Finder Actions 启动时会尝试将自身注册为登录项，以便重启后菜单栏应用仍可用。可在
  **系统设置 > 通用 > 登录项** 中管理。
- 应用不包含任何网络代码，不收集遥测数据，只读取你主动操作时访达中的选中项。

## 卸载

```sh
pluginkit -e ignore -i com.zhaoxiaolong.FinderActions.FinderActionsExtension
killall Finder
rm -rf /Applications/FinderActions.app ~/Applications/FinderActions.app
```

如果 **系统设置 > 通用 > 登录项** 中仍列出 FinderActions，请一并移除。从源码安装时，
`make reset` 也会停用扩展。

## 许可证

[MIT](LICENSE)
