import SwiftUI
import PhotosUI

struct PhotoGalleryView: View {
    @State private var photos: [URL] = CameraService.appPhotos()
    @State private var selectedPhoto: URL?
    @State private var pickerItems: [PhotosPickerItem] = []
    @State private var importedImage: UIImage?

    private let columns = [GridItem(.flexible(), spacing: 2), GridItem(.flexible(), spacing: 2), GridItem(.flexible(), spacing: 2)]

    var body: some View {
        Group {
            if photos.isEmpty && importedImage == nil {
                ContentUnavailableView("还没有照片", systemImage: "photo.on.rectangle.angled",
                                       description: Text("在相机页拍照后，照片会出现在这里；也可以从系统相册选一张预览。"))
            } else {
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 2) {
                        if let img = importedImage {
                            Image(uiImage: img).resizable().scaledToFill().frame(height: 120).clipped()
                        }
                        ForEach(photos, id: \.self) { url in
                            Button { selectedPhoto = url } label: {
                                if let data = try? Data(contentsOf: url), let img = UIImage(data: data) {
                                    Image(uiImage: img).resizable().scaledToFill().frame(height: 120).clipped()
                                } else {
                                    Rectangle().fill(.gray.opacity(0.3)).frame(height: 120)
                                }
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("应用内相册")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                PhotosPicker(selection: $pickerItems, maxSelectionCount: 1, matching: .images) {
                    Label("从系统相册选择", systemImage: "photo.badge.plus")
                }
            }
        }
        .onAppear { photos = CameraService.appPhotos() }
        .onChange(of: pickerItems) { _, newItems in
            guard let item = newItems.first else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: data) {
                    importedImage = img
                    let name = "导入_\(Int(Date().timeIntervalSince1970)).jpg"
                    try? data.write(to: CameraService.appPhotosDirectory.appendingPathComponent(name))
                    photos = CameraService.appPhotos()
                }
            }
        }
        .sheet(item: Binding(get: { selectedPhoto.map { PhotoPreview(url: $0) } }, set: { selectedPhoto = $0?.url })) { preview in
            VStack {
                if let data = try? Data(contentsOf: preview.url), let img = UIImage(data: data) {
                    Image(uiImage: img).resizable().scaledToFit()
                }
                Text(preview.url.lastPathComponent).font(.caption).foregroundStyle(.secondary).padding()
                ShareLink(item: preview.url) { Label("分享 / 导出这张照片", systemImage: "square.and.arrow.up") }
                    .buttonStyle(.borderedProminent).padding(.bottom)
            }.padding()
        }
    }
}

struct PhotoPreview: Identifiable { let url: URL; var id: URL { url } }
