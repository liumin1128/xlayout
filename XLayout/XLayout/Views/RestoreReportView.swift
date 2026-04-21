import SwiftUI

/// 恢复结果报告视图
struct RestoreReportView: View {
    let report: RestoreReport
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 20) {
            // 标题
            Image(systemName: report.failedCount == 0 ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .font(.system(size: 40))
                .foregroundColor(report.failedCount == 0 ? .green : .orange)

            Text("恢复完成")
                .font(.headline)

            // 统计
            HStack(spacing: 24) {
                StatBadge(label: "成功", count: report.successCount, color: .green)
                StatBadge(label: "失败", count: report.failedCount, color: .red)
            }

            // 详细结果
            if !report.results.isEmpty {
                ScrollView {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(report.results) { result in
                            HStack {
                                Text(result.statusText)
                                    .font(.caption)
                                    .frame(width: 20, alignment: .leading)

                                Text(result.appName)
                                    .fontWeight(.medium)

                                if let title = result.windowTitle, !title.isEmpty {
                                    Text("- \(title)")
                                        .foregroundColor(.secondary)
                                        .lineLimit(1)
                                }

                                Spacer()
                            }
                            .font(.callout)
                        }
                    }
                    .padding(.horizontal)
                }
                .frame(maxHeight: 200)
            }

            Button("关闭") {
                dismiss()
            }
            .keyboardShortcut(.defaultAction)
        }
        .padding(30)
        .frame(minWidth: 400)
    }
}

struct StatBadge: View {
    let label: String
    let count: Int
    let color: Color

    var body: some View {
        VStack {
            Text("\(count)")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}
