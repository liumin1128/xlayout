## ADDED Requirements

### Requirement: 保存布局为 JSON 文件
系统 SHALL 将捕获的窗口布局序列化为 JSON 格式并持久化存储，JSON 结构 SHALL 兼容 Layoutish-Layouts.json 格式。

#### Scenario: 保存新布局
- **WHEN** 用户触发保存布局操作并提供布局名称
- **THEN** 系统 SHALL 创建一条布局记录，包含 id（UUID）、name、createdAt、updatedAt、icon、monitorConfig 和 windows 字段，并写入 JSON 存储文件

#### Scenario: JSON 格式兼容 Layoutish
- **WHEN** 布局保存完成
- **THEN** 生成的 JSON 数据 SHALL 可被 Layoutish 应用解析，字段名和数据类型与 Layoutish-Layouts.json 完全一致

### Requirement: 加载布局列表
系统 SHALL 在启动时从 JSON 文件加载所有已保存的布局列表。

#### Scenario: 正常加载
- **WHEN** 应用启动且存储文件存在
- **THEN** 系统 SHALL 读取并解析所有已保存的布局，在界面中展示布局列表

#### Scenario: 首次启动无存储文件
- **WHEN** 应用首次启动，存储文件不存在
- **THEN** 系统 SHALL 创建空的存储文件并显示空布局列表

#### Scenario: 存储文件损坏
- **WHEN** JSON 文件格式损坏无法解析
- **THEN** 系统 SHALL 提示用户文件损坏，并提供创建新文件（备份旧文件）的选项

### Requirement: 删除布局
系统 SHALL 允许用户删除已保存的布局。

#### Scenario: 删除指定布局
- **WHEN** 用户选择删除某个布局
- **THEN** 系统 SHALL 从存储中移除该布局并更新 JSON 文件

### Requirement: 更新布局
系统 SHALL 允许用户覆盖更新已保存的布局。

#### Scenario: 覆盖更新布局
- **WHEN** 用户选择更新已有布局
- **THEN** 系统 SHALL 用当前桌面窗口状态覆盖该布局的 windows 和 monitorConfig 数据，并更新 updatedAt 时间戳

### Requirement: 导入导出布局文件
系统 SHALL 支持导入外部 JSON 布局文件和导出当前布局为独立 JSON 文件。

#### Scenario: 导入 Layoutish 格式文件
- **WHEN** 用户选择导入一个 Layoutish-Layouts.json 文件
- **THEN** 系统 SHALL 解析文件内容并将布局合并到当前存储中，跳过 id 重复的布局

#### Scenario: 导出布局文件
- **WHEN** 用户选择导出所有布局
- **THEN** 系统 SHALL 将所有布局写入用户指定路径的 JSON 文件
