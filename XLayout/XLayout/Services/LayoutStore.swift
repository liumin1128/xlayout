import Foundation
import SwiftUI

/// 布局存储管理器，负责内存状态和 JSON 文件持久化
final class LayoutStore: ObservableObject {

    @Published var layouts: [Layout] = []
    @Published var errorMessage: String?

    private let fileManager = FileManager.default

    private var storageDirectory: URL {
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return appSupport.appendingPathComponent("XLayout", isDirectory: true)
    }

    private var storageFileURL: URL {
        storageDirectory.appendingPathComponent("layouts.json")
    }

    init() {
        loadLayouts()
    }

    // MARK: - CRUD 操作

    func addLayout(_ layout: Layout) {
        layouts.append(layout)
        saveLayouts()
    }

    func deleteLayout(id: String) {
        layouts.removeAll { $0.id == id }
        saveLayouts()
    }

    func updateLayout(id: String, with newLayout: Layout) {
        guard let index = layouts.firstIndex(where: { $0.id == id }) else { return }
        var updated = newLayout
        updated.updatedAt = Date().timeIntervalSinceReferenceDate
        layouts[index] = updated
        saveLayouts()
    }

    func updateLayoutWindows(id: String, monitorConfig: MonitorConfig, windows: [WindowInfo]) {
        guard let index = layouts.firstIndex(where: { $0.id == id }) else { return }
        layouts[index].monitorConfig = monitorConfig
        layouts[index].windows = windows
        layouts[index].updatedAt = Date().timeIntervalSinceReferenceDate
        saveLayouts()
    }

    // MARK: - JSON 文件读写

    func loadLayouts() {
        let url = storageFileURL

        guard fileManager.fileExists(atPath: url.path) else {
            layouts = []
            return
        }

        do {
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            layouts = try decoder.decode([Layout].self, from: data)
        } catch {
            // 文件损坏，备份旧文件并创建新文件
            handleCorruptedFile()
            errorMessage = "布局文件已损坏，已备份旧文件并创建新文件。"
        }
    }

    func saveLayouts() {
        do {
            // 确保目录存在
            try fileManager.createDirectory(at: storageDirectory, withIntermediateDirectories: true)

            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(layouts)
            try data.write(to: storageFileURL, options: .atomic)
        } catch {
            errorMessage = "保存失败: \(error.localizedDescription)"
        }
    }

    // MARK: - 导入导出

    func importLayouts(from url: URL) throws {
        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        let imported = try decoder.decode([Layout].self, from: data)

        let existingIds = Set(layouts.map(\.id))
        let newLayouts = imported.filter { !existingIds.contains($0.id) }

        layouts.append(contentsOf: newLayouts)
        saveLayouts()
    }

    func exportLayouts(to url: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(layouts)
        try data.write(to: url, options: .atomic)
    }

    // MARK: - 文件损坏处理

    private func handleCorruptedFile() {
        let url = storageFileURL
        guard fileManager.fileExists(atPath: url.path) else { return }

        let backupName = "layouts_backup_\(Int(Date().timeIntervalSince1970)).json"
        let backupURL = storageDirectory.appendingPathComponent(backupName)

        try? fileManager.moveItem(at: url, to: backupURL)
        layouts = []
        saveLayouts()
    }
}
