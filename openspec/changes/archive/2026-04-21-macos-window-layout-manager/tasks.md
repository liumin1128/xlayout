## 1. 项目初始化

- [x] 1.1 创建 Xcode 项目 (macOS App, SwiftUI, Swift, 目标 macOS 13+)，项目名 XLayout
- [x] 1.2 配置 Info.plist，添加辅助功能用途说明 (NSAccessibilityUsageDescription)
- [x] 1.3 配置 App Sandbox 关闭 (Hardened Runtime 保留)，配置签名

## 2. 数据模型层

- [x] 2.1 定义 WindowInfo 模型 (Codable)：id, frame, zIndex, isMinimized, appBundleId, appName, windowTitle, windowIndex, displayId
- [x] 2.2 定义 MonitorConfig 模型 (Codable)：displayCount, displayIds, displayNames, displayResolutions
- [x] 2.3 定义 Layout 模型 (Codable)：id, name, createdAt, updatedAt, icon, monitorConfig, windows
- [x] 2.4 确保 JSON 编解码与 Layoutish-Layouts.json 格式完全兼容（字段名、数据类型一致）

## 3. 窗口捕获模块 (window-capture)

- [x] 3.1 实现辅助功能权限检查工具类 (AccessibilityHelper)：检测权限状态、引导开启
- [x] 3.2 实现 WindowCaptureService：通过 AXUIElement API 遍历所有运行中应用的窗口
- [x] 3.3 提取每个窗口的 frame、title、index、minimized 状态等属性
- [x] 3.4 实现显示器信息采集：通过 NSScreen 获取 displayId、名称、分辨率
- [x] 3.5 为每个窗口确定所属 displayId，生成唯一 UUID
- [x] 3.6 组装完整的 Layout 对象（含 monitorConfig 和 windows 列表）

## 4. 布局持久化模块 (layout-persistence)

- [x] 4.1 实现 LayoutStore：管理布局列表的内存状态 (ObservableObject)
- [x] 4.2 实现 JSON 文件读写：存储路径 ~/Library/Application Support/XLayout/layouts.json
- [x] 4.3 实现布局 CRUD 操作：添加、删除、更新布局
- [x] 4.4 实现导入功能：读取外部 Layoutish JSON 文件并合并
- [x] 4.5 实现导出功能：将所有布局导出为 JSON 文件
- [x] 4.6 处理存储文件损坏场景：备份旧文件并创建新文件

## 5. 布局恢复模块 (layout-restore)

- [x] 5.1 实现 WindowMatcher：通过 bundleId + windowIndex 匹配当前窗口与布局记录
- [x] 5.2 实现窗口位置恢复：通过 AXUIElement 设置窗口 position 和 size
- [x] 5.3 实现应用重启逻辑：通过 NSWorkspace.openApplication 启动未运行的应用
- [x] 5.4 实现启动后窗口等待轮询机制（最长 10 秒超时）
- [x] 5.5 实现多显示器匹配策略：名称+分辨率匹配，缺失显示器时映射到主显示器
- [x] 5.6 实现恢复进度跟踪和结果报告（成功/失败/跳过）

## 6. UI 界面 (layout-ui)

- [x] 6.1 实现主窗口布局：NavigationSplitView 或 List 展示布局列表
- [x] 6.2 实现布局卡片/列表项组件：显示名称、图标、时间、窗口数量
- [x] 6.3 实现"保存当前布局"按钮和名称输入弹窗
- [x] 6.4 实现布局项的恢复按钮和恢复操作触发
- [x] 6.5 实现布局项的删除操作（滑动删除 + 确认对话框）
- [x] 6.6 实现布局详情视图：展示窗口列表（应用名、标题、显示器）
- [x] 6.7 实现辅助功能权限引导页面
- [x] 6.8 实现恢复进度/结果提示 UI
- [x] 6.9 实现空状态视图（无布局时的引导提示）

## 7. 集成与测试

- [x] 7.1 集成所有模块，完成端到端流程：捕获 → 保存 → 恢复
- [x] 7.2 测试多显示器场景下的捕获和恢复
- [x] 7.3 测试应用关闭后重新打开并恢复窗口位置
- [x] 7.4 测试 Layoutish JSON 文件的导入兼容性
- [x] 7.5 测试边界情况：无权限、文件损坏、应用启动超时
