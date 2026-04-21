## ADDED Requirements

### Requirement: 捕获所有可见窗口信息
系统 SHALL 通过 macOS Accessibility API 获取当前桌面所有可见窗口的完整信息，包括：appName、appBundleId、windowTitle、windowIndex、frame（origin + size）、zIndex、isMinimized、displayId。

#### Scenario: 正常捕获桌面窗口
- **WHEN** 用户触发窗口捕获操作
- **THEN** 系统返回当前桌面所有非隐藏窗口的信息列表，每个窗口包含完整的位置、大小、应用和显示器信息

#### Scenario: 应用有多个窗口
- **WHEN** 同一应用打开了多个窗口
- **THEN** 系统 SHALL 为每个窗口生成独立的记录，通过 windowIndex 区分，并正确记录每个窗口的独立位置和标题

#### Scenario: 窗口处于最小化状态
- **WHEN** 某个窗口处于最小化状态
- **THEN** 系统 SHALL 捕获该窗口并将 isMinimized 标记为 true，同时记录其最小化前的 frame 信息

### Requirement: 捕获多显示器配置
系统 SHALL 同时记录当前的显示器配置信息，包括：displayCount、displayIds、displayNames、displayResolutions。

#### Scenario: 多显示器环境
- **WHEN** 用户连接了多个显示器并触发捕获
- **THEN** 系统 SHALL 记录所有显示器的名称、分辨率和 ID，并正确标记每个窗口所属的 displayId

#### Scenario: 单显示器环境
- **WHEN** 用户仅使用一个显示器
- **THEN** 系统 SHALL 记录该显示器信息，displayCount 为 1，所有窗口的 displayId 均指向该显示器

### Requirement: 为每个窗口生成唯一标识
系统 SHALL 为每个捕获的窗口生成一个唯一的 UUID 作为 id 字段。

#### Scenario: 窗口 ID 唯一性
- **WHEN** 捕获操作完成
- **THEN** 每个窗口的 id 字段 SHALL 是一个有效的 UUID，且在同一布局内不重复

### Requirement: 辅助功能权限检查
系统 SHALL 在执行窗口捕获前检查是否拥有辅助功能权限。

#### Scenario: 无辅助功能权限
- **WHEN** 应用未获得辅助功能权限时尝试捕获窗口
- **THEN** 系统 SHALL 提示用户前往系统设置开启辅助功能权限，并不执行捕获操作

#### Scenario: 已有辅助功能权限
- **WHEN** 应用已获得辅助功能权限
- **THEN** 系统 SHALL 正常执行窗口捕获操作
