import AppKit
import ApplicationServices
import Foundation

/// 恢复结果状态
enum RestoreStatus {
    case success
    case failed(String)
    case skipped(String)
}

/// 单个窗口的恢复结果
struct WindowRestoreResult: Identifiable {
    let id = UUID()
    let appName: String
    let windowTitle: String?
    let status: RestoreStatus

    var statusText: String {
        switch status {
        case .success: return "✓"
        case .failed(let reason): return "✗ \(reason)"
        case .skipped(let reason): return "⊘ \(reason)"
        }
    }

    var isSuccess: Bool {
        if case .success = status { return true }
        return false
    }
}

/// 整体恢复报告
struct RestoreReport {
    var results: [WindowRestoreResult] = []
    var totalWindows: Int = 0

    var successCount: Int { results.filter(\.isSuccess).count }
    var failedCount: Int { results.filter { !$0.isSuccess }.count }
    var isComplete: Bool { results.count == totalWindows }
    var progress: Double {
        totalWindows > 0 ? Double(results.count) / Double(totalWindows) : 0
    }
}

/// 布局恢复服务
@MainActor
final class LayoutRestoreService: ObservableObject {

    @Published var isRestoring = false
    @Published var report = RestoreReport()
    @Published var currentWindowDescription: String?

    // MARK: - 恢复布局

    func restoreLayout(_ layout: Layout) async {
        guard AccessibilityHelper.isAccessibilityEnabled else { return }

        isRestoring = true
        report = RestoreReport()
        report.totalWindows = layout.windows.count

        let displayMapping = buildDisplayMapping(for: layout.monitorConfig)

        // 按应用分组
        let windowsByApp = Dictionary(grouping: layout.windows, by: \.appBundleId)

        for (bundleId, windows) in windowsByApp {
            let runningApp = NSWorkspace.shared.runningApplications.first {
                $0.bundleIdentifier == bundleId
            }

            if let app = runningApp {
                // 应用已运行，直接恢复窗口位置
                await restoreWindowsForApp(app, targetWindows: windows, displayMapping: displayMapping)
            } else {
                // 应用未运行，先启动
                await launchAndRestoreApp(bundleId: bundleId, targetWindows: windows, displayMapping: displayMapping)
            }
        }

        isRestoring = false
    }

    // MARK: - 恢复已运行应用的窗口

    private func restoreWindowsForApp(
        _ app: NSRunningApplication,
        targetWindows: [WindowInfo],
        displayMapping: [Int: Int]
    ) async {
        let appElement = AXUIElementCreateApplication(app.processIdentifier)
        var windowsRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(appElement, kAXWindowsAttribute as CFString, &windowsRef)

        guard result == .success, let axWindows = windowsRef as? [AXUIElement] else {
            for window in targetWindows {
                report.results.append(WindowRestoreResult(
                    appName: window.appName,
                    windowTitle: window.windowTitle,
                    status: .failed("无法获取窗口列表")
                ))
            }
            return
        }

        for targetWindow in targetWindows {
            currentWindowDescription = "\(targetWindow.appName) - \(targetWindow.windowTitle ?? "")"

            // 通过 windowIndex 匹配
            if targetWindow.windowIndex < axWindows.count {
                let axWindow = axWindows[targetWindow.windowIndex]
                let mappedDisplayId = displayMapping[targetWindow.displayId] ?? targetWindow.displayId
                let adjustedFrame = adjustFrameForDisplay(targetWindow, mappedDisplayId: mappedDisplayId)

                if setWindowPosition(axWindow, position: adjustedFrame.origin) &&
                   setWindowSize(axWindow, size: adjustedFrame.size) {
                    // 处理最小化
                    if targetWindow.isMinimized {
                        AXUIElementSetAttributeValue(axWindow, kAXMinimizedAttribute as CFString, true as CFTypeRef)
                    }
                    report.results.append(WindowRestoreResult(
                        appName: targetWindow.appName,
                        windowTitle: targetWindow.windowTitle,
                        status: .success
                    ))
                } else {
                    report.results.append(WindowRestoreResult(
                        appName: targetWindow.appName,
                        windowTitle: targetWindow.windowTitle,
                        status: .failed("设置窗口位置失败")
                    ))
                }
            } else {
                report.results.append(WindowRestoreResult(
                    appName: targetWindow.appName,
                    windowTitle: targetWindow.windowTitle,
                    status: .skipped("窗口索引超出范围")
                ))
            }
        }
    }

    // MARK: - 启动应用并恢复窗口

    private func launchAndRestoreApp(
        bundleId: String,
        targetWindows: [WindowInfo],
        displayMapping: [Int: Int]
    ) async {
        guard let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleId) else {
            for window in targetWindows {
                report.results.append(WindowRestoreResult(
                    appName: window.appName,
                    windowTitle: window.windowTitle,
                    status: .failed("应用未安装")
                ))
            }
            return
        }

        currentWindowDescription = "正在启动 \(targetWindows.first?.appName ?? bundleId)..."

        do {
            let config = NSWorkspace.OpenConfiguration()
            let app = try await NSWorkspace.shared.openApplication(at: appURL, configuration: config)

            // 轮询等待窗口出现（最长 10 秒）
            let deadline = Date().addingTimeInterval(10)
            var windowsAppeared = false

            while Date() < deadline {
                try? await Task.sleep(nanoseconds: 500_000_000) // 0.5秒

                let appElement = AXUIElementCreateApplication(app.processIdentifier)
                var windowsRef: CFTypeRef?
                let result = AXUIElementCopyAttributeValue(appElement, kAXWindowsAttribute as CFString, &windowsRef)

                if result == .success, let axWindows = windowsRef as? [AXUIElement], !axWindows.isEmpty {
                    windowsAppeared = true
                    await restoreWindowsForApp(app, targetWindows: targetWindows, displayMapping: displayMapping)
                    break
                }
            }

            if !windowsAppeared {
                for window in targetWindows {
                    report.results.append(WindowRestoreResult(
                        appName: window.appName,
                        windowTitle: window.windowTitle,
                        status: .failed("应用启动超时")
                    ))
                }
            }
        } catch {
            for window in targetWindows {
                report.results.append(WindowRestoreResult(
                    appName: window.appName,
                    windowTitle: window.windowTitle,
                    status: .failed("启动失败: \(error.localizedDescription)")
                ))
            }
        }
    }

    // MARK: - 窗口位置/大小设置

    private func setWindowPosition(_ window: AXUIElement, position: CGPoint) -> Bool {
        var pos = position
        guard let value = AXValueCreate(.cgPoint, &pos) else { return false }
        return AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, value) == .success
    }

    private func setWindowSize(_ window: AXUIElement, size: CGSize) -> Bool {
        var sz = size
        guard let value = AXValueCreate(.cgSize, &sz) else { return false }
        return AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, value) == .success
    }

    // MARK: - 多显示器映射

    /// 构建显示器 ID 映射：布局中的 displayId → 当前实际 displayId
    /// 基于显示器名称和分辨率匹配
    private func buildDisplayMapping(for savedConfig: MonitorConfig) -> [Int: Int] {
        let currentScreens = NSScreen.screens
        var mapping: [Int: Int] = [:]

        for (savedIndex, savedId) in savedConfig.displayIds.enumerated() {
            let savedName = savedIndex < savedConfig.displayNames.count ? savedConfig.displayNames[savedIndex] : ""
            let savedRes = savedIndex < savedConfig.displayResolutions.count ? savedConfig.displayResolutions[savedIndex] : nil

            var bestMatch: Int?
            var bestScore = 0

            for (currentIndex, screen) in currentScreens.enumerated() {
                let currentId = currentIndex + 1
                var score = 0

                // 名称匹配
                if screen.localizedName == savedName { score += 2 }

                // 分辨率匹配
                if let res = savedRes,
                   Int(screen.frame.width) == res.width,
                   Int(screen.frame.height) == res.height {
                    score += 1
                }

                if score > bestScore {
                    bestScore = score
                    bestMatch = currentId
                }
            }

            mapping[savedId] = bestMatch ?? 1 // 无匹配则映射到主显示器
        }

        return mapping
    }

    /// 根据显示器映射调整窗口 frame
    private func adjustFrameForDisplay(_ window: WindowInfo, mappedDisplayId: Int) -> CGRect {
        // 如果显示器 ID 没变，直接使用原始 frame
        if mappedDisplayId == window.displayId {
            return window.rect
        }

        // 显示器变化时，将窗口映射到主显示器
        let screens = NSScreen.screens
        guard mappedDisplayId <= screens.count else {
            return window.rect
        }

        let targetScreen = screens[mappedDisplayId - 1]
        let adjustedOrigin = CGPoint(
            x: targetScreen.frame.origin.x + (window.origin.x - targetScreen.frame.origin.x).truncatingRemainder(dividingBy: max(targetScreen.frame.width, 1)),
            y: targetScreen.frame.origin.y + (window.origin.y - targetScreen.frame.origin.y).truncatingRemainder(dividingBy: max(targetScreen.frame.height, 1))
        )

        return CGRect(origin: adjustedOrigin, size: window.size)
    }
}
