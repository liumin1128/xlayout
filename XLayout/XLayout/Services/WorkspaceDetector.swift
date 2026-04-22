import Foundation

/// 工作区路径探测器：从应用状态文件中提取窗口对应的工作区路径
/// 支持 VS Code / VS Code Insiders / Cursor
enum WorkspaceDetector {

    /// 支持工作区检测的 bundleId → Application Support 子目录名
    private static let supportedApps: [String: String] = [
        "com.microsoft.VSCode": "Code",
        "com.microsoft.VSCodeInsiders": "Code - Insiders",
        "com.todesktop.230313mzl4w4u92": "Cursor",
    ]

    /// URL scheme 映射（Sandbox 友好，不需要 Process）
    static let urlSchemes: [String: String] = [
        "com.microsoft.VSCode": "vscode",
        "com.microsoft.VSCodeInsiders": "vscode-insiders",
        "com.todesktop.230313mzl4w4u92": "cursor",
    ]

    static func isSupported(_ bundleId: String) -> Bool {
        supportedApps[bundleId] != nil
    }

    // MARK: - 捕获阶段：读取活跃工作区路径

    /// 读取应用的 storage.json，返回当前活跃窗口的 folderUri 路径列表
    static func activeWorkspacePaths(for bundleId: String) -> [String] {
        guard let dirName = supportedApps[bundleId] else { return [] }

        let storagePath = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/\(dirName)/User/globalStorage/storage.json")

        guard let data = try? Data(contentsOf: storagePath),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let backup = json["backupWorkspaces"] as? [String: Any],
              let folders = backup["folders"] as? [[String: String]] else {
            return []
        }

        return folders.compactMap { entry in
            guard let uri = entry["folderUri"],
                  let url = URL(string: uri) else { return nil }
            return url.path
        }
    }

    /// 根据窗口标题匹配工作区路径
    /// VS Code 标题格式: "文件名 — 项目名 — Visual Studio Code" 或 "项目名 — Visual Studio Code"
    static func matchWorkspacePath(
        windowTitle: String?,
        activeWorkspaces: [String]
    ) -> String? {
        guard let title = windowTitle, !title.isEmpty else { return nil }

        let separator = " \u{2014} " // em dash
        let parts = title.components(separatedBy: separator)

        let projectName: String?
        if parts.count >= 2 {
            projectName = parts.count >= 3 ? parts[parts.count - 2] : parts[0]
        } else {
            projectName = nil
        }

        guard let name = projectName?.trimmingCharacters(in: .whitespaces), !name.isEmpty else {
            return nil
        }

        return activeWorkspaces.first { path in
            let lastComponent = URL(fileURLWithPath: path).lastPathComponent
                .removingPercentEncoding ?? URL(fileURLWithPath: path).lastPathComponent
            return lastComponent == name
        }
    }

    // MARK: - 恢复阶段：通过 URL scheme 打开项目窗口（Sandbox 友好）

    /// 通过 URL scheme 打开指定路径的窗口，返回是否成功发送
    @discardableResult
    static func openWindow(bundleId: String, path: String) -> Bool {
        guard let scheme = urlSchemes[bundleId] else { return false }

        // vscode://file/<path>
        let urlString = "\(scheme)://file\(path)"
        guard let url = URL(string: urlString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? urlString) else {
            return false
        }

        NSWorkspace.shared.open(url)
        return true
    }
}
