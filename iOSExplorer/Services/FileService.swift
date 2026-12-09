import Foundation
import UIKit

@MainActor
final class FileService: ObservableObject {
    @Published var items: [FileItem] = []
    @Published var currentPath: [String] = []   // 相对于 Documents 的路径面包屑
    @Published var errorMessage: String?
    let fm = FileManager.default

    var rootURL: URL { fm.urls(for: .documentDirectory, in: .userDomainMask)[0] }
    var currentURL: URL { currentPath.reduce(rootURL) { $0.appendingPathComponent($1) } }
    var photosURL: URL {
        let u = rootURL.appendingPathComponent("相机照片", isDirectory: true)
        try? fm.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }

    func load(sort: FileSortOption = .name, query: String = "") {
        do {
            let urls = try fm.contentsOfDirectory(at: currentURL, includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey, .contentModificationDateKey], options: [.skipsHiddenFiles])
            var mapped: [FileItem] = try urls.map { url in
                let v = try url.resourceValues(forKeys: [.isDirectoryKey, .fileSizeKey, .contentModificationDateKey])
                let size: Int64 = (v.isDirectory ?? false) ? Int64(directorySize(url)) : Int64(v.fileSize ?? 0)
                return FileItem(url: url, name: url.lastPathComponent, isDirectory: v.isDirectory ?? false, size: size, modificationDate: v.contentModificationDate ?? Date())
            }
            if !query.isEmpty { mapped = mapped.filter { $0.name.localizedCaseInsensitiveContains(query) } }
            mapped.sort {
                if $0.isDirectory != $1.isDirectory { return $0.isDirectory }
                switch sort {
                case .name: return $0.name.localizedStandardCompare($1.name) == .orderedAscending
                case .size: return $0.size > $1.size
                case .date: return $0.modificationDate > $1.modificationDate
                }
            }
            items = mapped
        } catch { errorMessage = "读取文件夹失败：\(error.localizedDescription)" }
    }

    func directorySize(_ url: URL) -> Int {
        guard let e = fm.enumerator(at: url, includingPropertiesForKeys: [.fileSizeKey]) else { return 0 }
        return e.reduce(0) { acc, item in acc + (((item as? URL).flatMap { try? $0.resourceValues(forKeys: [.fileSizeKey]).fileSize }) ?? 0) }
    }
    var sandboxUsedBytes: Int64 { Int64(directorySize(rootURL)) }

    func enter(_ item: FileItem) { guard item.isDirectory else { return }; currentPath.append(item.name); }
    func navigate(toBreadcrumb index: Int) { currentPath = Array(currentPath.prefix(index)) } // index 0 = 根目录
    func goUp() { if !currentPath.isEmpty { currentPath.removeLast() } }

    func createFolder(named name: String) {
        do { try fm.createDirectory(at: currentURL.appendingPathComponent(name), withIntermediateDirectories: false) }
        catch { errorMessage = "新建文件夹失败：\(error.localizedDescription)" }
    }
    func createTextFile(named name: String) {
        let url = currentURL.appendingPathComponent(name.hasSuffix(".txt") ? name : name + ".txt")
        try? "这是由「iOS 探索者」创建的示例文件。\n创建时间：\(AppFormatters.date(Date()))\n".write(to: url, atomically: true, encoding: .utf8)
    }
    func delete(_ item: FileItem) {
        do { try fm.removeItem(at: item.url) } catch { errorMessage = "删除失败：\(error.localizedDescription)" }
    }
    func rename(_ item: FileItem, to newName: String) {
        do { try fm.moveItem(at: item.url, to: item.url.deletingLastPathComponent().appendingPathComponent(newName)) }
        catch { errorMessage = "重命名失败：\(error.localizedDescription)" }
    }
    func move(_ item: FileItem, toFolderNamed folder: String) {
        // 移动到当前目录下的指定文件夹（文件夹不存在则先创建）
        do {
            let destDir = currentURL.appendingPathComponent(folder, isDirectory: true)
            try fm.createDirectory(at: destDir, withIntermediateDirectories: true)
            try fm.moveItem(at: item.url, to: destDir.appendingPathComponent(item.name))
        } catch { errorMessage = "移动失败：\(error.localizedDescription)" }
    }
    func importFile(from source: URL) {
        let secured = source.startAccessingSecurityScopedResource()
        defer { if secured { source.stopAccessingSecurityScopedResource() } }
        do {
            var dest = currentURL.appendingPathComponent(source.lastPathComponent)
            if fm.fileExists(atPath: dest.path) {
                dest = currentURL.appendingPathComponent("\(source.deletingPathExtension().lastPathComponent)-副本.\(source.pathExtension)")
            }
            try fm.copyItem(at: source, to: dest)
        } catch { errorMessage = "导入失败：\(error.localizedDescription)" }
    }
}
