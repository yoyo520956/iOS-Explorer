import SwiftUI
import UIKit

struct SettingsView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("关于") {
                    HStack(spacing: 14) {
                        Image(systemName: "cpu.fill")
                            .font(.system(size: 40))
                            .foregroundStyle(.blue)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("iOS 探索者").font(.headline)
                            Text("版本 1.1.0（构建 1）").font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                    Text("一款只做一件事的应用：查看这台 iPhone / iPad 的全部硬件信息。包括机型、芯片、内存、存储、屏幕、电池、网络、传感器与相机硬件参数，全部来自 iOS 公开 API。")
                        .font(.subheadline)
                    LabeledContent("发布仓库") {
                        Text("github.com/yoyo520956/iOS-Explorer").font(.caption).foregroundStyle(.secondary)
                    }
                    LabeledContent("包标识") {
                        Text("com.yoyo520956.iosexplorer").font(.caption).foregroundStyle(.secondary)
                    }
                    LabeledContent("本机机型") {
                        Text("\(DeviceInfoService.marketingName)（\(DeviceInfoService.machineIdentifier)）")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                Section("数据说明") {
                    Text("本应用不联网、不收集、不上传任何信息。所有硬件数据都只在本机读取并显示；点「硬件」页任意一行即可复制该项内容，也可一键复制全部。")
                        .font(.footnote).foregroundStyle(.secondary)
                    Text("以下数据苹果未向普通应用开放，本应用在对应行明确标注「系统未开放」，不存在绕过手段：真实 UDID、电池健康度与循环次数、电池温度、原彩显示开关、销售型号（A 编号）等。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("系统") {
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Label("打开系统设置", systemImage: "gearshape.fill")
                    }
                }
            }
            .navigationTitle("设置与关于")
        }
    }
}
