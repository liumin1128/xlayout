import SwiftUI

/// 布局列表主视图
struct LayoutListView: View {
    @EnvironmentObject var layoutStore: LayoutStore
    @StateObject private var restoreService = LayoutRestoreService()
    @State private var showingSaveSheet = false
    @State private var showingImportPicker = false
    @State private var showingExportPicker = false
    @State private var showingRestoreReport = false
    @State private var selectedLayout: Layout?
    @State private var layoutToDelete: Layout?
    @State private var showDeleteConfirm = false
    @State private var newLayoutName = ""

    private let captureService = WindowCaptureService()

    var body: some View {
        NavigationSplitView {
            layoutSidebar
        } detail: {
            if let layout = selectedLayout {
                LayoutDetailView(layout: layout)
            } else {
                Text("选择一个布局查看详情")
                    .foregroundColor(.secondary)
            }
        }
        .toolbar {
            toolbarContent
        }
        .sheet(isPresented: $showingSaveSheet) {
            saveLayoutSheet
        }
        .sheet(isPresented: $showingRestoreReport) {
            RestoreReportView(report: restoreService.report)
        }
        .fileImporter(isPresented: $showingImportPicker, allowedContentTypes: [.json]) { result in
            handleImport(result)
        }
        .fileExporter(isPresented: $showingExportPicker, document: LayoutDocument(layouts: layoutStore.layouts), contentType: .json, defaultFilename: "XLayout-Layouts.json") { result in
            // 导出完成
        }
        .alert("确认删除", isPresented: $showDeleteConfirm) {
            Button("删除", role: .destructive) {
                if let layout = layoutToDelete {
                    layoutStore.deleteLayout(id: layout.id)
                    if selectedLayout?.id == layout.id {
                        selectedLayout = nil
                    }
                }
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("确定要删除布局「\(layoutToDelete?.name ?? "")」吗？此操作不可恢复。")
        }
        .alert("错误", isPresented: .init(
            get: { layoutStore.errorMessage != nil },
            set: { if !$0 { layoutStore.errorMessage = nil } }
        )) {
            Button("确定") { layoutStore.errorMessage = nil }
        } message: {
            Text(layoutStore.errorMessage ?? "")
        }
        .overlay {
            if restoreService.isRestoring {
                restoreProgressOverlay
            }
        }
    }

    // MARK: - 侧边栏

    @ViewBuilder
    private var layoutSidebar: some View {
        if layoutStore.layouts.isEmpty {
            emptyStateView
        } else {
            List(layoutStore.layouts, selection: $selectedLayout) { layout in
                LayoutRowView(layout: layout)
                    .tag(layout)
                    .contextMenu {
                        Button("恢复布局") {
                            Task { await restoreLayout(layout) }
                        }
                        Button("更新布局") {
                            updateLayout(layout)
                        }
                        Divider()
                        Button("删除", role: .destructive) {
                            layoutToDelete = layout
                            showDeleteConfirm = true
                        }
                    }
                    .swipeActions(edge: .trailing) {
                        Button("删除", role: .destructive) {
                            layoutToDelete = layout
                            showDeleteConfirm = true
                        }
                    }
                    .swipeActions(edge: .leading) {
                        Button("恢复") {
                            Task { await restoreLayout(layout) }
                        }
                        .tint(.blue)
                    }
            }
            .listStyle(.sidebar)
        }
    }

    // MARK: - 空状态

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "rectangle.3.group")
                .font(.system(size: 48))
                .foregroundColor(.secondary)

            Text("还没有保存的布局")
                .font(.headline)
                .foregroundColor(.secondary)

            Text("点击工具栏的「保存布局」按钮来保存当前窗口布局")
                .font(.callout)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Button("保存当前布局") {
                showingSaveSheet = true
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - 工具栏

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Button {
                showingSaveSheet = true
            } label: {
                Label("保存布局", systemImage: "plus.rectangle.on.rectangle")
            }
        }
        ToolbarItem {
            if let layout = selectedLayout {
                Button {
                    Task { await restoreLayout(layout) }
                } label: {
                    Label("恢复布局", systemImage: "arrow.counterclockwise.circle")
                }
            }
        }
        ToolbarItem {
            Menu {
                Button("导入布局...") { showingImportPicker = true }
                Button("导出所有布局...") { showingExportPicker = true }
            } label: {
                Label("更多", systemImage: "ellipsis.circle")
            }
        }
    }

    // MARK: - 保存弹窗

    private var saveLayoutSheet: some View {
        VStack(spacing: 20) {
            Text("保存当前布局")
                .font(.headline)

            TextField("布局名称", text: $newLayoutName)
                .textFieldStyle(.roundedBorder)
                .frame(width: 300)

            HStack {
                Button("取消") {
                    showingSaveSheet = false
                    newLayoutName = ""
                }
                .keyboardShortcut(.cancelAction)

                Button("保存") {
                    saveCurrentLayout()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(newLayoutName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(30)
    }

    // MARK: - 恢复进度

    private var restoreProgressOverlay: some View {
        VStack(spacing: 16) {
            ProgressView(value: restoreService.report.progress)
                .frame(width: 200)

            Text(restoreService.currentWindowDescription ?? "正在恢复...")
                .font(.callout)
                .foregroundColor(.secondary)

            Text("\(restoreService.report.results.count) / \(restoreService.report.totalWindows)")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(30)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - 操作

    private func saveCurrentLayout() {
        let name = newLayoutName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }

        if let layout = captureService.captureCurrentLayout(name: name) {
            layoutStore.addLayout(layout)
        }

        showingSaveSheet = false
        newLayoutName = ""
    }

    private func restoreLayout(_ layout: Layout) async {
        await restoreService.restoreLayout(layout)
        showingRestoreReport = true
    }

    private func updateLayout(_ layout: Layout) {
        let config = captureService.captureMonitorConfig()
        let windows = captureService.captureAllWindows()
        layoutStore.updateLayoutWindows(id: layout.id, monitorConfig: config, windows: windows)
    }

    private func handleImport(_ result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            do {
                guard url.startAccessingSecurityScopedResource() else { return }
                defer { url.stopAccessingSecurityScopedResource() }
                try layoutStore.importLayouts(from: url)
            } catch {
                layoutStore.errorMessage = "导入失败: \(error.localizedDescription)"
            }
        case .failure(let error):
            layoutStore.errorMessage = "选择文件失败: \(error.localizedDescription)"
        }
    }
}

// MARK: - Layout 需要 Hashable 来支持 List selection

extension Layout: Hashable {
    static func == (lhs: Layout, rhs: Layout) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}
