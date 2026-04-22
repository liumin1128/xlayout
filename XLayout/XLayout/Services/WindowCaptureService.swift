import AppKit
import ApplicationServices
import CoreGraphics

/// 窗口捕获服务：通过 Accessibility API 获取所有窗口信息
final class WindowCaptureService {

    // MARK: - 捕获完整布局

    /// 捕获当前桌面所有窗口，组装为 Layout 对象
    func captureCurrentLayout(name: String, icon: String = "rectangle.3.group") -> Layout? {
        guard AccessibilityHelper.isAccessibilityEnabled else { return nil }

        let monitorConfig = captureMonitorConfig()
        let windows = captureAllWindows()

        return Layout.create(
            name: name,
            icon: icon,
            monitorConfig: monitorConfig,
            windows: windows
        )
    }

    // MARK: - 显示器信息采集

    func captureMonitorConfig() -> MonitorConfig {
        let screens = NSScreen.screens

        var displayIds: [Int] = []
        var displayNames: [String] = []
        var displayResolutions: [DisplayResolution] = []

        for (index, screen) in screens.enumerated() {
            let displayId = index + 1
            displayIds.append(displayId)
            displayNames.append(screen.localizedName)
            displayResolutions.append(DisplayResolution(
                width: Int(screen.frame.width),
                height: Int(screen.frame.height)
            ))
        }

        let description = displayNames.joined(separator: " + ")

        return MonitorConfig(
            displayCount: screens.count,
            displayIds: displayIds,
            displayNames: displayNames,
            displayResolutions: displayResolutions,
            description: description
        )
    }

    // MARK: - 窗口捕获

    func captureAllWindows() -> [WindowInfo] {
        let runningApps = NSWorkspace.shared.runningApplications.filter {
            $0.activationPolicy == .regular
        }

        var allWindows: [WindowInfo] = []
        var globalZIndex = 0

        // 获取窗口 Z 序（通过 CGWindowList）
        let zOrderMap = buildZOrderMap()

        for app in runningApps {
            guard let bundleId = app.bundleIdentifier else { continue }
            let pid = app.processIdentifier

            let appElement = AXUIElementCreateApplication(pid)
            var windowsRef: CFTypeRef?
            let result = AXUIElementCopyAttributeValue(appElement, kAXWindowsAttribute as CFString, &windowsRef)

            guard result == .success, let axWindows = windowsRef as? [AXUIElement] else { continue }

            for (windowIndex, axWindow) in axWindows.enumerated() {
                guard let windowInfo = extractWindowInfo(
                    from: axWindow,
                    appName: app.localizedName ?? bundleId,
                    appBundleId: bundleId,
                    pid: pid,
                    windowIndex: windowIndex,
                    zOrderMap: zOrderMap,
                    fallbackZIndex: &globalZIndex
                ) else { continue }

                allWindows.append(windowInfo)
            }
        }

        // 按 zIndex 排序
        allWindows.sort { $0.zIndex < $1.zIndex }

        return allWindows
    }

    // MARK: - 窗口属性提取

    private func extractWindowInfo(
        from axWindow: AXUIElement,
        appName: String,
        appBundleId: String,
        pid: pid_t,
        windowIndex: Int,
        zOrderMap: [CGWindowID: Int],
        fallbackZIndex: inout Int
    ) -> WindowInfo? {
        // 获取窗口位置
        var positionRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(axWindow, kAXPositionAttribute as CFString, &positionRef) == .success else {
            return nil
        }
        var position = CGPoint.zero
        AXValueGetValue(positionRef as! AXValue, .cgPoint, &position)

        // 获取窗口大小
        var sizeRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(axWindow, kAXSizeAttribute as CFString, &sizeRef) == .success else {
            return nil
        }
        var size = CGSize.zero
        AXValueGetValue(sizeRef as! AXValue, .cgSize, &size)

        // 跳过太小的窗口（可能是隐藏辅助窗口）
        guard size.width > 1 && size.height > 1 else { return nil }

        // 获取标题
        var titleRef: CFTypeRef?
        AXUIElementCopyAttributeValue(axWindow, kAXTitleAttribute as CFString, &titleRef)
        let title = titleRef as? String

        // 获取最小化状态
        var minimizedRef: CFTypeRef?
        AXUIElementCopyAttributeValue(axWindow, kAXMinimizedAttribute as CFString, &minimizedRef)
        let isMinimized = (minimizedRef as? Bool) ?? false

        // 确定 zIndex
        let zIndex: Int
        if let cgWindowId = findCGWindowID(pid: pid, position: position, size: size),
           let z = zOrderMap[cgWindowId] {
            zIndex = z
        } else {
            zIndex = fallbackZIndex
            fallbackZIndex += 1
        }

        // 确定所属显示器
        let displayId = determineDisplayId(for: CGRect(origin: position, size: size))

        return WindowInfo.create(
            origin: position,
            size: size,
            zIndex: zIndex,
            isMinimized: isMinimized,
            appBundleId: appBundleId,
            appName: appName,
            windowTitle: title,
            windowIndex: windowIndex,
            displayId: displayId
        )
    }

    // MARK: - Z 序构建

    /// 通过 CGWindowList 构建窗口 Z 序映射
    private func buildZOrderMap() -> [CGWindowID: Int] {
        guard let windowList = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            return [:]
        }

        var map: [CGWindowID: Int] = [:]
        for (index, info) in windowList.enumerated() {
            if let windowId = info[kCGWindowNumber as String] as? CGWindowID {
                map[windowId] = index
            }
        }
        return map
    }

    /// 通过 PID + 窗口位置/大小匹配 CGWindowList 获取 CGWindowID（公开 API）
    private func findCGWindowID(pid: pid_t, position: CGPoint, size: CGSize) -> CGWindowID? {
        guard let windowList = CGWindowListCopyWindowInfo(
            [.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID
        ) as? [[String: Any]] else {
            return nil
        }

        for info in windowList {
            guard let ownerPID = info[kCGWindowOwnerPID as String] as? Int32,
                  ownerPID == pid,
                  let bounds = info[kCGWindowBounds as String] as? [String: Any],
                  let x = bounds["X"] as? CGFloat,
                  let y = bounds["Y"] as? CGFloat,
                  let w = bounds["Width"] as? CGFloat,
                  let h = bounds["Height"] as? CGFloat,
                  let windowId = info[kCGWindowNumber as String] as? CGWindowID else {
                continue
            }

            if abs(x - position.x) < 2 && abs(y - position.y) < 2 &&
               abs(w - size.width) < 2 && abs(h - size.height) < 2 {
                return windowId
            }
        }

        return nil
    }

    // MARK: - 显示器归属判定

    /// 根据窗口中心点判定所属显示器
    private func determineDisplayId(for windowRect: CGRect) -> Int {
        let screens = NSScreen.screens
        let centerX = windowRect.origin.x + windowRect.size.width / 2
        let centerY = windowRect.origin.y + windowRect.size.height / 2
        let center = CGPoint(x: centerX, y: centerY)

        var maxOverlap: CGFloat = 0
        var bestDisplayId = 1

        for (index, screen) in screens.enumerated() {
            let displayId = index + 1
            let intersection = windowRect.intersection(screen.frame)
            if !intersection.isNull {
                let overlap = intersection.width * intersection.height
                if overlap > maxOverlap {
                    maxOverlap = overlap
                    bestDisplayId = displayId
                }
            }
        }

        // 如果没有交集，使用中心点最近的屏幕
        if maxOverlap == 0 {
            var minDist = CGFloat.infinity
            for (index, screen) in screens.enumerated() {
                let screenCenter = CGPoint(
                    x: screen.frame.midX,
                    y: screen.frame.midY
                )
                let dist = hypot(center.x - screenCenter.x, center.y - screenCenter.y)
                if dist < minDist {
                    minDist = dist
                    bestDisplayId = index + 1
                }
            }
        }

        return bestDisplayId
    }
}
