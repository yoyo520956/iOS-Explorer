import Foundation

enum AppFormatters {
    static func bytes(_ value: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: value, countStyle: .file)
    }
    static func date(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "yyyy年M月d日 HH:mm"
        return f.string(from: date)
    }
    static func percent(_ used: Int64, _ total: Int64) -> Double {
        guard total > 0 else { return 0 }
        return Double(used) / Double(total)
    }
}
