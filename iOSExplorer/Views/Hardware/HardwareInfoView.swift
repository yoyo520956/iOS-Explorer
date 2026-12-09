import SwiftUI
import UIKit

struct HardwareInfoView: View {
@State private var sections: [DeviceInfoSection] = []
@State private var copied = false

var body: some View {
NavigationStack {
List {
if copied {
Section { Label("已复制到剪贴板", systemImage: "checkmark.circle.fill").foregroundStyle(.green)}
}
ForEach(sections) { section in
Section {
ForEach(section.items) { item in
HStack(spacing: 12) {
Image(systemName: item.systemImage).foregroundStyle(.blue).frame(width: 26)
VStack(alignment:.leading, spacing: 2) {
Text(item.title).font(.subheadline).foregroundStyle(.secondary)
Text(item.value).font(.body)
}
Spacer()
Image(systemName: "doc.on.doc").font(.caption).foregroundStyle(.tertiary)
}
.contentShape(Rectangle())
.onTapGesture {
UIPasteboard.general.string = "\(item.title)：\(item.value)"
withAnimation { copied = true}
DispatchQueue.main.asyncAfter(deadline:.now() + 1.5) { withAnimation { copied = false}}
}
}
} header: {
Label(section.title, systemImage: section.systemImage)
}
}
Section {
Button {
UIPasteboard.general.string = sections.map { "\n" + $0.items.map { "\($0.title)：\($0.value)"}.joined(separator: "\n")}.joined(separator: "\n\n")
withAnimation { copied = true}
} label: { Label("复制全部硬件信息", systemImage: "doc.on.doc.fill")}
} footer: {
Text("说明：以上均为 iOS 公开 API 提供的信息。真实 UDID、电池温度、原彩开关等系统未开放的数据已在对应行注明，任何普通应用都无法获取。点击任意一行可复制该项内容。")
}
}
.navigationTitle("硬件信息")
.toolbar { Button { sections = DeviceInfoService.allSections()} label: { Label("刷新", systemImage: "arrow.clockwise")}}
.onAppear { if sections.isEmpty { sections = DeviceInfoService.allSections()}}
}
}
}
