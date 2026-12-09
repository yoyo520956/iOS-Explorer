import Foundation

struct FileItem: Identifiable, Hashable {
    let url: URL
    let name: String
    let isDirectory: Bool
    let size: Int64
    let modificationDate: Date
    var id: URL { url }

    var systemImage: String {
        if isDirectory { return "folder.fill" }
        switch url.pathExtension.lowercased() {
        case "jpg", "jpeg", "png", "heic", "gif": return "photo.fill"
        case "mp4", "mov": return "film.fill"
        case "mp3", "wav", "m4a": return "music.note"
        case "pdf": return "doc.richtext.fill"
        case "txt", "md", "json", "swift": return "doc.text.fill"
        case "zip": return "archivebox.fill"
        default: return "doc.fill"
        }
    }
}

enum FileSortOption: String, CaseIterable, Identifiable {
    case name = "按名称"
    case size = "按大小"
    case date = "按修改时间"
    var id: String { rawValue }
}
