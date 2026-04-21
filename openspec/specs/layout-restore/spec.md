## ADDED Requirements

### Requirement: 恢复已有窗口位置
系统 SHALL 将当前已打开的窗口移动到布局记录中保存的位置和大小。

#### Scenario: 窗口存在且匹配
- **WHEN** 用户点击恢复布局，且布局中的应用窗口当前已打开
- **THEN** 系统 SHALL 通过 Accessibility API 将该窗口移动到记录的 frame 位置，并调整为记录的大小

#### Scenario: 同一应用多个窗口匹配
- **WHEN** 布局中记录了某应用的多个窗口，且该应用当前也有多个窗口打开
- **THEN** 系统 SHALL 按 windowIndex 顺序匹配窗口并分别恢复位置

#### Scenario: 最小化窗口的恢复
- **WHEN** 布局记录中某窗口 isMinimized 为 true
- **THEN** 系统 SHALL 将对应窗口最小化

### Requirement: 重新启动已关闭的应用并恢复窗口
系统 SHALL 在恢复布局时，对于布局中记录但当前未运行的应用，自动启动该应用并恢复窗口位置。

#### Scenario: 应用已关闭需重新打开
- **WHEN** 布局中记录了某应用的窗口，但该应用当前未运行
- **THEN** 系统 SHALL 通过 appBundleId 启动该应用，等待其窗口出现后设置窗口位置和大小

#### Scenario: 应用启动超时
- **WHEN** 启动应用后 10 秒内窗口未出现
- **THEN** 系统 SHALL 跳过该应用的窗口恢复，并在恢复报告中标记为失败

#### Scenario: 应用无法启动
- **WHEN** appBundleId 对应的应用未安装或无法启动
- **THEN** 系统 SHALL 跳过该窗口并在恢复报告中记录错误信息

### Requirement: 多显示器恢复策略
系统 SHALL 在恢复布局时处理显示器配置变化的情况。

#### Scenario: 显示器配置匹配
- **WHEN** 当前显示器配置与布局记录中的 monitorConfig 一致
- **THEN** 系统 SHALL 直接按记录的 frame 和 displayId 恢复所有窗口

#### Scenario: 显示器数量减少
- **WHEN** 当前可用显示器数量少于布局记录时
- **THEN** 系统 SHALL 将属于缺失显示器的窗口映射到主显示器上，保持相对位置比例

### Requirement: 恢复进度反馈
系统 SHALL 在恢复过程中向用户展示进度信息。

#### Scenario: 恢复过程中显示进度
- **WHEN** 布局恢复正在执行
- **THEN** 系统 SHALL 显示当前正在恢复的窗口信息和整体进度

#### Scenario: 恢复完成后显示结果
- **WHEN** 布局恢复完成
- **THEN** 系统 SHALL 显示恢复结果摘要，包括成功恢复的窗口数量和失败的窗口列表
