## Context

当前项目是一个全新的 macOS 原生应用，使用 Swift 开发。目标是替代/兼容 Layoutish 的窗口布局管理功能。macOS 提供了 Accessibility API（AXUIElement）来查询和操控窗口，以及 NSWorkspace/NSRunningApplication 来管理应用生命周期。项目从零开始，无遗留代码约束。

参考数据格式来自 `Layoutish-Layouts.json`，核心结构包含：布局元信息（name、id、icon、timestamps）、显示器配置（monitorConfig）、窗口列表（windows，含 frame/appBundleId/windowTitle/zIndex/displayId 等字段）。

## Goals / Non-Goals

**Goals:**
- 通过 Accessibility API 准确捕获所有可见窗口的位置、大小及关联信息
- 布局 JSON 格式与 Layoutish 完全兼容，支持导入/导出
- 可靠地恢复窗口布局，包括重新启动已关闭的应用
- 简洁直观的 SwiftUI 用户界面
- 支持多显示器场景

**Non-Goals:**
- 不实现菜单栏常驻（Menu Bar App）模式，第一版仅做标准窗口应用
- 不实现快捷键绑定（后续迭代）
- 不实现自动检测显示器变化并恢复布局
- 不做 iOS/iPadOS 支持
- 不实现窗口布局的云同步

## Decisions

### 1. 应用架构：SwiftUI + AppKit Bridging

**选择**: SwiftUI 作为 UI 层，AppKit 处理窗口操控逻辑  
**理由**: SwiftUI 提供声明式 UI 开发效率，但窗口操控必须通过 AppKit/Accessibility API。采用 MVVM 模式，ViewModel 封装业务逻辑，View 层保持纯 SwiftUI。  
**替代方案**: 纯 AppKit — 开发效率较低；Electron — 非原生，体验差。

### 2. 窗口捕获：AXUIElement API

**选择**: 使用 ApplicationServices 框架的 AXUIElement API  
**理由**: 这是 macOS 官方提供的窗口信息查询和操控接口，能获取窗口位置、大小、标题、最小化状态等，也能设置窗口位置和大小。CGWindowListCopyWindowInfo 只能读取不能操控，而 AXUIElement 兼具读写能力。  
**替代方案**: CGWindowListCopyWindowInfo — 只读，无法用于恢复；私有 API — 不稳定且影响 App Store 上架。

### 3. 数据持久化：JSON 文件存储

**选择**: 直接读写 JSON 文件，使用 Swift Codable 协议  
**理由**: 兼容 Layoutish 数据格式是硬性需求，JSON 文件简单透明，用户可手动编辑和备份。存储路径使用 `~/Library/Application Support/XLayout/` 目录。  
**替代方案**: Core Data — 过重且不方便互通；SQLite — 不必要的复杂度；UserDefaults — 不适合存储大量结构化数据。

### 4. 应用重启策略：NSWorkspace.open + 延时定位

**选择**: 通过 `NSWorkspace.shared.openApplication(at:)` 启动应用，启动后通过轮询等待窗口出现，再设置窗口位置  
**理由**: macOS 没有直接"启动应用并指定窗口位置"的 API。启动后需等待应用创建窗口，然后通过 AXUIElement 设置位置。  
**替代方案**: AppleScript — 兼容性差，不同应用行为不一致；Launch Services — 底层 API，NSWorkspace 已封装。

### 5. 显示器匹配策略：基于显示器名称 + 分辨率

**选择**: 使用显示器名称和分辨率组合作为匹配标识  
**理由**: displayId 在重启/重新连接后可能变化，不可靠。显示器名称+分辨率组合在实际使用中足够稳定。若匹配失败则使用相对位置映射到当前可用显示器。

## Risks / Trade-offs

- **[辅助功能权限]** → 应用必须获得辅助功能权限才能操控窗口。首次启动时引导用户开启，提供清晰的权限请求说明。
- **[应用重启延迟]** → 关闭的应用重新启动需要时间，窗口可能延迟出现。采用异步轮询机制（最多等待 10 秒），超时则跳过该窗口并提示用户。
- **[全屏/Split View 窗口]** → Accessibility API 对全屏窗口的操控有限。第一版跳过全屏窗口，记录但不恢复。
- **[权限沙盒]** → 若需上架 App Store，沙盒限制可能影响 Accessibility API 使用。第一版不做沙盒，直接签名分发。
- **[窗口匹配准确性]** → 同一应用可能有多个窗口，使用 bundleId + windowTitle + windowIndex 三元组匹配。标题可能变化，窗口顺序可能改变，存在误匹配风险。
