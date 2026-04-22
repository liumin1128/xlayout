import SwiftUI

/// 主界面：根据辅助功能权限状态展示不同视图
struct ContentView: View {
    @EnvironmentObject var layoutStore: LayoutStore
    @State private var hasAccessibility = AccessibilityHelper.isAccessibilityEnabled
    @State private var checkTimer: Timer?

    var body: some View {
        Group {
            if hasAccessibility {
                LayoutListView()
            } else {
                AccessibilityGuideView(hasAccessibility: $hasAccessibility)
            }
        }
        .frame(minWidth: 500, minHeight: 400)
        .onAppear {
            AccessibilityHelper.requestAccessibility()
            startAccessibilityCheck()
        }
        .onDisappear {
            checkTimer?.invalidate()
        }
    }

    private func startAccessibilityCheck() {
        checkTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { _ in
            let enabled = AccessibilityHelper.isAccessibilityEnabled
            if enabled != hasAccessibility {
                hasAccessibility = enabled
            }
            if enabled {
                checkTimer?.invalidate()
            }
        }
    }
}
