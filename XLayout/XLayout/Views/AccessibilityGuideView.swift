import SwiftUI

/// 辅助功能权限引导页面
struct AccessibilityGuideView: View {
    @Binding var hasAccessibility: Bool

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "lock.shield")
                .font(.system(size: 64))
                .foregroundColor(.accentColor)

            Text("需要辅助功能权限")
                .font(.title)
                .fontWeight(.bold)

            Text("XLayout 需要辅助功能权限来读取和操控窗口位置，以实现窗口布局的保存和恢复功能。")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 400)

            VStack(alignment: .leading, spacing: 12) {
                Label("打开系统设置 → 隐私与安全性 → 辅助功能", systemImage: "1.circle.fill")
                Label("找到 XLayout 并开启权限", systemImage: "2.circle.fill")
                Label("权限开启后此页面将自动跳转", systemImage: "3.circle.fill")
            }
            .font(.callout)
            .foregroundColor(.secondary)

            Button("打开系统设置") {
                AccessibilityHelper.openAccessibilitySettings()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

            Button("重新检查权限") {
                hasAccessibility = AccessibilityHelper.isAccessibilityEnabled
            }
            .buttonStyle(.bordered)
        }
        .padding(40)
    }
}
