import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("首页", systemImage: "house.fill") }
            FileManagerView()
                .tabItem { Label("文件", systemImage: "folder.fill") }
            CameraView()
                .tabItem { Label("相机", systemImage: "camera.fill") }
            HardwareInfoView()
                .tabItem { Label("硬件", systemImage: "cpu.fill") }
            SettingsView()
                .tabItem { Label("设置", systemImage: "gearshape.fill") }
        }
        .tint(.blue)
    }
}

#Preview { ContentView() }
