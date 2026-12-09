import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("概览", systemImage: "house.fill") }
            HardwareInfoView()
                .tabItem { Label("硬件", systemImage: "cpu.fill") }
            SettingsView()
                .tabItem { Label("设置", systemImage: "gearshape.fill") }
        }
        .tint(.blue)
    }
}

#Preview { ContentView() }
