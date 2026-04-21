import AppKit
import ApplicationServices

/// 辅助功能权限检查工具
enum AccessibilityHelper {

    /// 检查是否拥有辅助功能权限
    static var isAccessibilityEnabled: Bool {
        AXIsProcessTrusted()
    }

    /// 请求辅助功能权限（弹出系统对话框）
    static func requestAccessibility() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
        AXIsProcessTrustedWithOptions(options)
    }

    /// 打开系统偏好设置的辅助功能页面
    static func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
}
