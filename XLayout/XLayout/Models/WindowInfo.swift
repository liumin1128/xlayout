import Foundation

/// 窗口信息模型，兼容 Layoutish JSON 格式
struct WindowInfo: Codable, Identifiable {
    let id: String
    let frame: [[Double]]  // [[x, y], [width, height]]
    let zIndex: Int
    let isMinimized: Bool
    let appBundleId: String
    let appName: String
    var windowTitle: String?
    let windowIndex: Int
    let displayId: Int
    var workspacePath: String?

    // MARK: - 便利属性

    var origin: CGPoint {
        guard frame.count >= 2, frame[0].count >= 2 else { return .zero }
        return CGPoint(x: frame[0][0], y: frame[0][1])
    }

    var size: CGSize {
        guard frame.count >= 2, frame[1].count >= 2 else { return .zero }
        return CGSize(width: frame[1][0], height: frame[1][1])
    }

    var rect: CGRect {
        CGRect(origin: origin, size: size)
    }

    // MARK: - 工厂方法

    static func create(
        origin: CGPoint,
        size: CGSize,
        zIndex: Int,
        isMinimized: Bool,
        appBundleId: String,
        appName: String,
        windowTitle: String?,
        windowIndex: Int,
        displayId: Int,
        workspacePath: String? = nil
    ) -> WindowInfo {
        WindowInfo(
            id: UUID().uuidString,
            frame: [[Double(origin.x), Double(origin.y)], [Double(size.width), Double(size.height)]],
            zIndex: zIndex,
            isMinimized: isMinimized,
            appBundleId: appBundleId,
            appName: appName,
            windowTitle: windowTitle,
            windowIndex: windowIndex,
            displayId: displayId,
            workspacePath: workspacePath
        )
    }
}
