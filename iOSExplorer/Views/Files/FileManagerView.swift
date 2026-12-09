import SwiftUI
import UniformTypeIdentifiers
import UIKit

struct FileManagerView: View {
    @StateObject private var service = FileService()
    @State private var sort: FileSortOption = .name
    @State private var query = ""
    @State private var showNewFolder = false
    @State private var showNewFile = false
    @State private var showImporter = false
    @State private var newName = ""
    @State private var renaming: FileItem?
    @State private var renameText = ""
    @State private var moving: FileItem?
    @State private var moveFolderName = ""
    @State private var deleting: FileItem?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                breadcrumbBar
                Divider()
                content
                storageFooter
            }
            .navigationTitle("文件管理")
            .searchable(text: $query, prompt: "搜索当前文件夹")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Picker("排序方式", selection: $sort) { ForEach(FileSortOption.allCases) { Text($0.rawValue).tag($0) } }
                    } label: { Label("排序", systemImage: "arrow.up.arrow.down") }
                }
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button { newName = ""; showNewFolder = true } label: { Label("新建文件夹", systemImage: "folder.badge.plus") }
                        Button { newName = ""; showNewFile = true } label: { Label("新建文本文件", systemImage: "doc.badge.plus") }
                        Button { showImporter = true } label: { Label("从系统文件导入", systemImage: "square.and.arrow.down") }
                    } label: { Image(systemName: "plus.circle.fill") }
                }
            }
            .onAppear { service.load(sort: sort, query: query) }
            .onChange(of: sort) { _, _ in service.load(sort: sort, query: query) }
            .onChange(of: query) { _, _ in service.load(sort: sort, query: query) }
            .onChange(of: service.currentPath) { _, _ in service.load(sort: sort, query: query) }
            .alert("新建文件夹", isPresented: $showNewFolder) {
                TextField("文件夹名称", text: $newName)
                Button("取消", role: .cancel) {}
                Button("创建") { if !newName.isEmpty { service.createFolder(named: newName); service.load(sort: sort, query: query) } }
            }
            .alert("新建文本文件", isPresented: $showNewFile) {
                TextField("文件名称", text: $newName)
                Button("取消", role: .cancel) {}
                Button("创建") { if !newName.isEmpty { service.createTextFile(named: newName); service.load(sort: sort, query: query) } }
            }
            .alert("重命名", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
                TextField("新名称", text: $renameText)
                Button("取消", role: .cancel) { renaming = nil }
                Button("保存") { if let item = renaming, !renameText.isEmpty { service.rename(item, to: renameText); renaming = nil; service.load(sort: sort, query: query) } }
            }
            .alert("移动到文件夹", isPresented: Binding(get: { moving != nil }, set: { if !$0 { moving = nil } })) {
                TextField("目标文件夹名称（当前目录内）", text: $moveFolderName)
                Button("取消", role: .cancel) { moving = nil }
                Button("移动") { if let item = moving, !moveFolderName.isEmpty { service.move(item, toFolderNamed: moveFolderName); moving = nil; service.load(sort: sort, query: query) } }
            } message: { Text("文件将被移动到当前目录下的该文件夹中，不存在会自动创建。") }
            .confirmationDialog("确定删除「\(deleting?.name ?? "")」吗？此操作不可恢复。", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }), titleVisibility: .visible) {
                Button("删除", role: .destructive) { if let item = deleting { service.delete(item); deleting = nil; service.load(sort: sort, query: query) } }
                Button("取消", role: .cancel) { deleting = nil }
            }
            .sheet(isPresented: $showImporter) {
                DocumentPicker { url in service.importFile(from: url); service.load(sort: sort, query: query) }
                    .ignoresSafeArea()
            }
            .alert("提示", isPresented: Binding(get: { service.errorMessage != nil }, set: { if !$0 { service.errorMessage = nil } })) {
                Button("好的", role: .cancel) { service.errorMessage = nil }
            } message: { Text(service.errorMessage ?? "") }
        }
    }

    private var breadcrumbBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                breadcrumbButton(title: "此应用", index: 0)
                ForEach(Array(service.currentPath.enumerated()), id: \.offset) { idx, name in
                    Image(systemName: "chevron.right").font(.caption2).foregroundStyle(.secondary)
                    breadcrumbButton(title: name, index: idx + 1)
                }
                Spacer()
            }.padding(.horizontal).padding(.vertical, 8)
        }.background(Color(.secondarySystemBackground))
    }
    private func breadcrumbButton(title: String, index: Int) -> some View {
        Button { service.navigate(toBreadcrumb: index) } label: {
            Text(title).font(.subheadline.weight(.medium))
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(index == service.currentPath.count ? Color.blue.opacity(0.15) : Color.clear, in: Capsule())
        }
    }

    @ViewBuilder private var content: some View {
        if service.items.isEmpty {
            ContentUnavailableView("此文件夹为空", systemImage: "folder", description: Text("点右上角 + 新建文件夹，或从系统文件导入。相机拍摄的照片会出现在「相机照片」文件夹里。"))
        } else {
            List(service.items) { item in
                Button {
                    if item.isDirectory { service.enter(item) }
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: item.systemImage).font(.title3)
                            .foregroundStyle(item.isDirectory ? .orange : .blue).frame(width: 30)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.name).foregroundStyle(.primary).lineLimit(1)
                            Text(item.isDirectory ? "文件夹" : "\(AppFormatters.bytes(item.size)) · \(AppFormatters.date(item.modificationDate))")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if item.isDirectory { Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary) }
                    }
                }
                .swipeActions(edge: .trailing) {
                    Button(role: .destructive) { deleting = item } label: { Label("删除", systemImage: "trash") }
                    Button { renaming = item; renameText = item.name } label: { Label("重命名", systemImage: "pencil") }.tint(.orange)
                    Button { moving = item; moveFolderName = "" } label: { Label("移动", systemImage: "folder") }.tint(.purple)
                }
                .swipeActions(edge: .leading) {
                    if !item.isDirectory { ShareLink(item: item.url) { Label("分享", systemImage: "square.and.arrow.up") }.tint(.blue) }
                }
            }.listStyle(.plain)
        }
    }

    private var storageFooter: some View {
        HStack {
            Image(systemName: "internaldrive.fill").foregroundStyle(.blue)
            Text("应用沙盒已占用 \(AppFormatters.bytes(service.sandboxUsedBytes)) · 设备可用 \(AppFormatters.bytes(DeviceInfoService.freeStorage))")
                .font(.caption).foregroundStyle(.secondary)
            Spacer()
            if !service.currentPath.isEmpty { Button("返回上级") { service.goUp() }.font(.caption) }
        }.padding(.horizontal).padding(.vertical, 8).background(Color(.secondarySystemBackground))
    }
}

struct DocumentPicker: UIViewControllerRepresentable {
    var onPick: (URL) -> Void
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [UTType.item], asCopy: true)
        picker.delegate = context.coordinator
        picker.allowsMultipleSelection = false
        return picker
    }
    func updateUIViewController(_ vc: UIDocumentPickerViewController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }
    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let onPick: (URL) -> Void
        init(onPick: @escaping (URL) -> Void) { self.onPick = onPick }
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            if let url = urls.first { onPick(url) }
        }
    }
}
