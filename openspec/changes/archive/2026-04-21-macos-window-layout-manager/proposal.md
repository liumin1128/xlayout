## Why

macOS 用户在多显示器、多应用工作流中频繁需要切换窗口布局，但系统没有内置的窗口布局保存和恢复功能。现有第三方工具（如 Layoutish）提供了类似能力，但我们需要一个开源的 Swift 原生实现，可自定义扩展，并兼容 Layoutish 的 JSON 数据格式。

## What Changes

- 新建一个 macOS 原生 Swift 应用（SwiftUI + AppKit）
- 通过 macOS Accessibility API 读取当前桌面所有窗口信息（应用名、bundleId、窗口标题、位置、大小、显示器、z-index、最小化状态等）
- 将窗口布局保存为 JSON 文件，数据格式兼容 `Layoutish-Layouts.json`
- 提供布局列表 UI，用户可点击已保存的布局进行恢复
- 恢复时，若窗口已存在则移动到目标位置；若应用已关闭则重新启动应用并恢复窗口位置
- 支持多显示器配置记录与匹配

## Capabilities

### New Capabilities
- `window-capture`: 通过 Accessibility API 捕获当前桌面所有窗口的位置、大小、应用信息和显示器归属
- `layout-persistence`: 将窗口布局序列化/反序列化为 JSON 格式（兼容 Layoutish 数据结构），支持增删改查
- `layout-restore`: 恢复已保存的窗口布局，包括移动现有窗口和重新启动已关闭的应用
- `layout-ui`: SwiftUI 界面，展示布局列表、保存/删除/恢复操作入口

### Modified Capabilities

（无已有能力需修改）

## Impact

- **新增代码**: 完整的 macOS Swift 应用项目（Xcode 工程）
- **系统权限**: 需要 macOS 辅助功能权限（Accessibility）以操控窗口
- **依赖**: 纯 Swift 实现，依赖 AppKit、SwiftUI、ApplicationServices 框架
- **兼容性**: 目标 macOS 13+ (Ventura)，支持 Apple Silicon 和 Intel
- **数据格式**: 兼容 Layoutish-Layouts.json 格式，方便数据互通
