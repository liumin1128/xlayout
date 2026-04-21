import Foundation

/// 布局模型，兼容 Layoutish JSON 格式
/// createdAt/updatedAt 使用 macOS 参考日期（自2001-01-01起的秒数）
struct Layout: Codable, Identifiable {
    let id: String
    var name: String
    var createdAt: Double
    var updatedAt: Double
    var icon: String
    var monitorConfig: MonitorConfig
    var windows: [WindowInfo]

    // MARK: - 便利属性

    var createdDate: Date {
        Date(timeIntervalSinceReferenceDate: createdAt)
    }

    var updatedDate: Date {
        Date(timeIntervalSinceReferenceDate: updatedAt)
    }

    // MARK: - 工厂方法

    static func create(
        name: String,
        icon: String = "rectangle.3.group",
        monitorConfig: MonitorConfig,
        windows: [WindowInfo]
    ) -> Layout {
        let now = Date().timeIntervalSinceReferenceDate
        return Layout(
            id: UUID().uuidString,
            name: name,
            createdAt: now,
            updatedAt: now,
            icon: icon,
            monitorConfig: monitorConfig,
            windows: windows
        )
    }
}
