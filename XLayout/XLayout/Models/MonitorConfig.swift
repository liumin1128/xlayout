import Foundation

/// 显示器分辨率
struct DisplayResolution: Codable {
    let width: Int
    let height: Int
}

/// 显示器配置模型，兼容 Layoutish JSON 格式
struct MonitorConfig: Codable {
    let displayCount: Int
    let displayIds: [Int]
    let displayNames: [String]
    let displayResolutions: [DisplayResolution]
    var description: String?
}
