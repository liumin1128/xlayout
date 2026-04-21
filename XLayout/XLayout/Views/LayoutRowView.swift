import SwiftUI

/// 布局列表行视图
struct LayoutRowView: View {
    let layout: Layout

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: layout.icon)
                .font(.title2)
                .foregroundColor(.accentColor)
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 4) {
                Text(layout.name)
                    .font(.headline)
                    .lineLimit(1)

                HStack(spacing: 8) {
                    Label("\(layout.windows.count) 个窗口", systemImage: "macwindow")
                    Label("\(layout.monitorConfig.displayCount) 个显示器", systemImage: "display")
                }
                .font(.caption)
                .foregroundColor(.secondary)

                Text(layout.updatedDate, style: .relative)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .padding(.vertical, 4)
    }
}
