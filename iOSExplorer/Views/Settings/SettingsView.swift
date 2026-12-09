import SwiftUI
import AVFoundation
import Photos
import UIKit

struct SettingsView: View {
    @State private var cameraStatus = AVCaptureDevice.authorizationStatus(for: .video)
    @State private var micStatus = AVCaptureDevice.authorizationStatus(for: .audio)
    @State private var photoStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)

    private func text(_ s: AVAuthorizationStatus) -> String {
        switch s { case .authorized: return "已允许"; case .denied: return "已拒绝"; case .restricted: return "受限制"; case .notDetermined: return "未询问"; @unknown default: return "未知" }
    }
    private func text(_ s: PHAuthorizationStatus) -> String {
        switch s { case .authorized: return "已允许"; case .limited: return "仅部分照片"; case .denied: return "已拒绝"; case .restricted: return "受限制"; case .notDetermined: return "未询问"; @unknown default: return "未知" }
    }

    var body: some View {
        NavigationStack {
            List {
                Section("权限状态一览") {
                    row(icon: "camera.fill", name: "相机", value: text(cameraStatus))
                    row(icon: "photo.on.rectangle.angled", name: "照片库", value: text(photoStatus))
                    row(icon: "mic.fill", name: "麦克风", value: text(micStatus))
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    } label: { Label("前往系统设置修改权限", systemImage: "gearshape.fill") }
                }
                Section("存储") {
                    LabeledContent("应用沙盒占用") { Text(AppFormatters.bytes(FileServiceHelper.sandboxUsed)).foregroundStyle(.secondary) }
                    Text("文件都保存在本应用的沙盒 Documents 文件夹中，卸载应用会被系统一并删除。").font(.footnote).foregroundStyle(.secondary)
                }
                Section("关于") {
                    HStack(spacing: 14) {
                        Image(systemName: "magnifyingglass.circle.fill").font(.system(size: 44)).foregroundStyle(.blue)
                        VStack(alignment: .leading) {
                            Text("iOS 探索者").font(.headline)
                            Text("版本 1.0.0（构建 1）").font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                    Text("一个集文件管理、相机与硬件信息于一体的工具应用：像 Windows 资源管理器一样浏览应用内文件，用相机拍照留存，并查看 iOS 系统公开的全部硬件信息。").font(.subheadline)
                    LabeledContent("发布仓库") { Text("github.com/yoyo520956/iOS-Explorer").font(.caption).foregroundStyle(.secondary) }
                    LabeledContent("包标识") { Text("com.yoyo520956.iosexplorer").font(.caption).foregroundStyle(.secondary) }
                }
                Section("沙盒限制说明") {
                    Text("受 iOS 沙盒机制限制，本应用只能访问：① 自己的沙盒文件夹；② 经你授权的照片库内容；③ 通过系统文件选择器由你手动选定的文件。无法、也不会尝试访问其他应用的私有数据或系统根目录。").font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("设置与关于")
            .onAppear {
                cameraStatus = AVCaptureDevice.authorizationStatus(for: .video)
                micStatus = AVCaptureDevice.authorizationStatus(for: .audio)
                photoStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)
            }
        }
    }
    private func row(icon: String, name: String, value: String) -> some View {
        LabeledContent { Text(value).foregroundStyle(value == "已允许" ? .green : .orange) } label: { Label(name, systemImage: icon) }
    }
}

enum FileServiceHelper {
    static var sandboxUsed: Int64 {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        guard let e = FileManager.default.enumerator(at: docs, includingPropertiesForKeys: [.fileSizeKey]) else { return 0 }
        return e.reduce(Int64(0)) { acc, item in acc + Int64(((item as? URL).flatMap { try? $0.resourceValues(forKeys: [.fileSizeKey]).fileSize }) ?? 0) }
    }
}
