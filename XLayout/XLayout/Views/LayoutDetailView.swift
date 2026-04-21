import SwiftUI

/// 布局详情视图：展示窗口列表
struct LayoutDetailView: View {
    let layout: Layout

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // 头部信息
                headerSection

                Divider()

                // 显示器配置
                monitorSection

                Divider()

                // 窗口列表
                windowsSection
            }
            .padding(20)
        }
        .navigationTitle(layout.name)
    }

    // MARK: - 头部

    private var headerSection: some View {
        HStack(spacing: 16) {
            Image(systemName: layout.icon)
                .font(.system(size: 36))
                .foregroundColor(.accentColor)

            VStack(alignment: .leading, spacing: 4) {
                Text(layout.name)
                    .font(.title2)
                    .fontWeight(.bold)

                HStack {
                    Text("创建于 \(layout.createdDate.formatted())")
                    Text("·")
                    Text("更新于 \(layout.updatedDate.formatted())")
                }
                .font(.caption)
                .foregroundColor(.secondary)
            }
        }
    }

    // MARK: - 显示器配置

    private var monitorSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("显示器配置")
                .font(.headline)

            ForEach(Array(layout.monitorConfig.displayNames.enumerated()), id: \.offset) { index, name in
                HStack {
                    Image(systemName: "display")
                        .foregroundColor(.secondary)
                    Text(name)
                    Spacer()
                    if index < layout.monitorConfig.displayResolutions.count {
                        let res = layout.monitorConfig.displayResolutions[index]
                        Text("\(res.width) × \(res.height)")
                            .foregroundColor(.secondary)
                            .font(.callout)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    // MARK: - 窗口列表

    private var windowsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("窗口列表 (\(layout.windows.count))")
                .font(.headline)

            ForEach(layout.windows) { window in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(window.appName)
                            .fontWeight(.medium)

                        if let title = window.windowTitle, !title.isEmpty {
                            Text(title)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text("显示器 \(window.displayId)")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        Text("\(Int(window.size.width))×\(Int(window.size.height))")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }

                    if window.isMinimized {
                        Image(systemName: "minus.circle.fill")
                            .foregroundColor(.orange)
                            .font(.caption)
                    }
                }
                .padding(.vertical, 4)

                if window.id != layout.windows.last?.id {
                    Divider()
                }
            }
        }
    }
}
