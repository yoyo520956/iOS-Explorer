import Foundation
import AVFoundation
import UIKit
import Photos

final class CameraService: NSObject, ObservableObject {
    let session = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()
    private var videoInput: AVCaptureDeviceInput?
    @Published var isUsingFrontCamera = false
    @Published var flashMode: AVCaptureDevice.FlashMode = .off
    @Published var lastPhoto: UIImage?
    @Published var errorMessage: String?
    private let sessionQueue = DispatchQueue(label: "com.yoyo520956.iosexplorer.camera")

    var flashModeText: String {
        switch flashMode { case .on: return "开启"; case .auto: return "自动"; default: return "关闭" }
    }
    func cycleFlash() { flashMode = flashMode == .off ? .auto : (flashMode == .auto ? .on : .off) }

    func configure() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            self.session.beginConfiguration()
            self.session.sessionPreset = .photo
            self.addInput(position: self.isUsingFrontCamera ? .front : .back)
            if self.session.canAddOutput(self.photoOutput) { self.session.addOutput(self.photoOutput) }
            self.session.commitConfiguration()
            if !self.session.isRunning { self.session.startRunning() }
        }
    }
    private func addInput(position: AVCaptureDevice.Position) {
        if let old = videoInput { session.removeInput(old); videoInput = nil }
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position)
            ?? AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: device), session.canAddInput(input)
        else {
            DispatchQueue.main.async { self.errorMessage = "未找到可用摄像头（模拟器没有相机硬件）" }
            return
        }
        session.addInput(input); videoInput = input
    }
    func switchCamera() {
        isUsingFrontCamera.toggle()
        sessionQueue.async { [weak self] in
            guard let self else { return }
            self.session.beginConfiguration()
            self.addInput(position: self.isUsingFrontCamera ? .front : .back)
            self.session.commitConfiguration()
        }
    }
    func stop() { sessionQueue.async { [weak self] in if self?.session.isRunning == true { self?.session.stopRunning() } } }

    func capturePhoto() {
        let settings = AVCapturePhotoSettings()
        if videoInput?.device.hasFlash == true { settings.flashMode = flashMode }
        photoOutput.capturePhoto(with: settings, delegate: self)
    }

    static var appPhotosDirectory: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("相机照片", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }
    static func appPhotos() -> [URL] {
        let urls = (try? FileManager.default.contentsOfDirectory(at: appPhotosDirectory, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        return urls.filter { ["jpg", "jpeg", "png", "heic"].contains($0.pathExtension.lowercased()) }
            .sorted { ($0.lastPathComponent) > ($1.lastPathComponent) }
    }
}

extension CameraService: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        guard error == nil, let data = photo.fileDataRepresentation(), let image = UIImage(data: data) else {
            DispatchQueue.main.async { self.errorMessage = "拍照失败，请重试" }
            return
        }
        // 1) 保存到 App 内「相机照片」文件夹（文件管理中可见）
        let name = "IMG_\(Int(Date().timeIntervalSince1970)).jpg"
        try? data.write(to: Self.appPhotosDirectory.appendingPathComponent(name))
        // 2) 同时保存到系统照片库（需相册写入权限，失败不影响 App 内保存）
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else { return }
            PHPhotoLibrary.shared().performChanges { PHAssetCreationRequest.creationRequestForAsset(from: image) }
        }
        DispatchQueue.main.async { self.lastPhoto = image }
    }
}
