import SwiftUI
import UniformTypeIdentifiers

/// 用于 fileExporter 的布局文档类型
struct LayoutDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }

    let layouts: [Layout]

    init(layouts: [Layout]) {
        self.layouts = layouts
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        layouts = try JSONDecoder().decode([Layout].self, from: data)
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(layouts)
        return FileWrapper(regularFileWithContents: data)
    }
}
