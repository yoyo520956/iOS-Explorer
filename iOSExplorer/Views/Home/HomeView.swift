import SwiftUI
import UIKit

struct HomeView: View {
    @State private var batteryLevel: Float = UIDevice.current.batteryLevel
    private var total = DeviceInfoService.totalStorage
    private var free = DeviceInfoService.freeStorage
    private var used: Int64 { max(0, total - free) }
    private var storageFraction: Double { AppFormatters.percent(used, total) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    headerCard
                    storageCard
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                        infoCard(icon: "memorychip.fill", color: .purple, title: "总内存",
                                 value: AppFormatters.bytes(Int64(ProcessInfo.processInfo.physicalMemory)))
                        infoCard(icon: batteryLevel < 0 ? "battery.0" : "battery.75", color: .green, title: "电池电量",
                                 value: batteryLevel < 0 ? "未知" : "\(Int(batteryLevel * 100))%")
                        infoCard(icon: "cpu.fill", color: .orange, title: "处理器",
                                 value: "\(ProcessInfo.processInfo.processorCount) 核 · arm64")
                        infoCard(icon: "display", color: .pink, title: "屏幕刷新率",
                                 value: "\(UIScreen.main.maximumFramesPerSecond) Hz")
                    }
                    tipsCard
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("iOS 探索者")
            .onAppear {
                UIDevice.current.isBatteryMonitoringEnabled = true
                batteryLevel = UIDevice.current.batteryLevel
            }
        }
    }

    private var headerCard: some View {
        ZStack(alignment: .bottomLeading) {
            LinearGradient(colors: [.blue, .purple, .indigo], startPoint: .topLeading, endPoint: .bottomTrailing)
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: "iphone.gen3").font(.system(size: 36)).foregroundStyle(.white.opacity(0.9))
                Text(DeviceInfoService.marketingName).font(.title2.bold()).foregroundStyle(.white)
                Text("\(UIDevice.current.name) · \(DeviceInfoService.machineIdentifier) · \(UIDevice.current.systemName) \(UIDevice.current.systemVersion)")
                    .font(.subheadline).foregroundStyle(.white.opacity(0.85))
            }.padding(20)
        }
        .frame(height: 170).clipShape(RoundedRectangle(cornerRadius: 24)).shadow(color: .blue.opacity(0.3), radius: 12, y: 6)
    }

    private var storageCard: some View {
        HStack(spacing: 20) {
            ZStack {
                Circle().stroke(Color.blue.opacity(0.15), lineWidth: 12)
                Circle().trim(from: 0, to: storageFraction)
                    .stroke(LinearGradient(colors: [.blue, .purple], startPoint: .top, endPoint: .bottom), style: StrokeStyle(lineWidth: 12, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack { Text(String(format: "%.0f%%", storageFraction * 100)).font(.title3.bold()); Text("已用").font(.caption).foregroundStyle(.secondary) }
            }.frame(width: 110, height: 110)
            VStack(alignment: .leading, spacing: 8) {
                Text("存储空间").font(.headline)
                Label("总容量 \(AppFormatters.bytes(total))", systemImage: "internaldrive")
                Label("已使用 \(AppFormatters.bytes(used))", systemImage: "chart.pie.fill")
                Label("可用 \(AppFormatters.bytes(free))", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
            }.font(.subheadline)
            Spacer()
        }
        .padding(20).background(Color(.secondarySystemGroupedBackground)).clipShape(RoundedRectangle(cornerRadius: 24))
    }

    private func infoCard(icon: String, color: Color, title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon).font(.title2).foregroundStyle(color)
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.headline).lineLimit(2).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(16)
        .background(Color(.secondarySystemGroupedBackground)).clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var tipsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("使用小贴士", systemImage: "lightbulb.fill").font(.headline).foregroundStyle(.orange)
            Text("本应用只做一件事：查看这台设备的全部硬件信息。「硬件」页按分组列出机型、芯片、内存、存储、屏幕、电池、网络、传感器与相机硬件参数，点任意一行即可复制，也可一键复制全部。系统未开放的数据（如电池健康度）会明确标注。")
                .font(.subheadline).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(20)
        .background(Color(.secondarySystemGroupedBackground)).clipShape(RoundedRectangle(cornerRadius: 24))
    }
}
