import SwiftUI
import AVFoundation
import UIKit

struct CameraPreviewView: UIViewRepresentable {
    let session: AVCaptureSession
    func makeUIView(context: Context) -> PreviewUIView { let v = PreviewUIView(); v.previewLayer.session = session; v.previewLayer.videoGravity = .resizeAspectFill; return v }
    func updateUIView(_ view: PreviewUIView, context: Context) {}
    final class PreviewUIView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
}

struct CameraView: View {
    static func latestSavedPhoto() -> UIImage? {
        guard let url = CameraService.appPhotos().first,
              let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }
    @StateObject private var camera = CameraService()
    @State private var showGrid = false
    @State private var permission: AVAuthorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                if permission == .authorized {
                    CameraPreviewView(session: camera.session).ignoresSafeArea(edges: .horizontal)
                    if showGrid { gridOverlay }
                    VStack {
                        topBar
                        Spacer()
                        bottomBar
                    }.padding()
                } else {
                    permissionView
                }
            }
            .navigationTitle("相机")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .onAppear {
                permission = AVCaptureDevice.authorizationStatus(for: .video)
                if permission == .authorized { camera.configure() }
                else if permission == .notDetermined {
                    AVCaptureDevice.requestAccess(for: .video) { granted in
                        DispatchQueue.main.async { permission = granted ? .authorized : .denied; if granted { camera.configure() } }
                    }
                }
            }
            .onDisappear { camera.stop() }
            .alert("提示", isPresented: Binding(get: { camera.errorMessage != nil }, set: { if !$0 { camera.errorMessage = nil } })) {
                Button("好的", role: .cancel) { camera.errorMessage = nil }
            } message: { Text(camera.errorMessage ?? "") }
        }
    }

    private var gridOverlay: some View {
        GeometryReader { geo in
            Path { p in
                for i in 1...2 {
                    let x = geo.size.width / 3 * CGFloat(i); p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x, y: geo.size.height))
                    let y = geo.size.height / 3 * CGFloat(i); p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: geo.size.width, y: y))
                }
            }.stroke(Color.white.opacity(0.5), lineWidth: 0.7)
        }.allowsHitTesting(false)
    }

    private var topBar: some View {
        HStack {
            Button { camera.cycleFlash() } label: {
                Label("闪光灯：\(camera.flashModeText)", systemImage: camera.flashMode == .off ? "bolt.slash.fill" : "bolt.fill")
                    .font(.subheadline.weight(.medium)).padding(.horizontal, 12).padding(.vertical, 8)
                    .background(.black.opacity(0.45), in: Capsule()).foregroundStyle(.white)
            }
            Spacer()
            Button { showGrid.toggle() } label: {
                Label(showGrid ? "关闭网格" : "网格线", systemImage: "grid")
                    .font(.subheadline.weight(.medium)).padding(.horizontal, 12).padding(.vertical, 8)
                    .background(.black.opacity(0.45), in: Capsule()).foregroundStyle(.white)
            }
        }
    }

    private var bottomBar: some View {
        HStack(alignment: .center) {
            NavigationLink { PhotoGalleryView() } label: {
                Group {
                    if let img = camera.lastPhoto ?? Self.latestSavedPhoto() {
                        Image(uiImage: img).resizable().scaledToFill()
                    } else { Image(systemName: "photo.on.rectangle.angled").foregroundStyle(.white) }
                }.frame(width: 52, height: 52).background(Color.white.opacity(0.2)).clipShape(RoundedRectangle(cornerRadius: 10))
            }
            Spacer()
            Button { camera.capturePhoto() } label: {
                ZStack { Circle().stroke(Color.white, lineWidth: 4).frame(width: 74, height: 74); Circle().fill(Color.white).frame(width: 62, height: 62) }
            }.accessibilityLabel("拍照")
            Spacer()
            Button { camera.switchCamera() } label: {
                Image(systemName: "arrow.triangle.2.circlepath.camera.fill").font(.title2).foregroundStyle(.white)
                    .frame(width: 52, height: 52).background(Color.white.opacity(0.2), in: Circle())
            }.accessibilityLabel("切换前后摄像头")
        }
    }

    private var permissionView: some View {
        VStack(spacing: 16) {
            Image(systemName: "camera.slash.fill").font(.system(size: 52)).foregroundStyle(.white.opacity(0.7))
            Text("需要相机权限才能拍照").font(.headline).foregroundStyle(.white)
            Text("本应用使用相机仅用于取景与拍照，照片保存在应用内文件夹和你的系统相册中，不会上传到任何服务器。请在系统设置中允许相机权限。")
                .font(.subheadline).foregroundStyle(.white.opacity(0.75)).multilineTextAlignment(.center).padding(.horizontal)
            Button("前往系统设置开启权限") {
                if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
            }.buttonStyle(.borderedProminent)
            Text("提示：模拟器没有真实相机硬件，请在真机上使用相机功能。").font(.caption).foregroundStyle(.white.opacity(0.6))
        }
    }
}
