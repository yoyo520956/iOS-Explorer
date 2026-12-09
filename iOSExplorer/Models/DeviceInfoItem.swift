import Foundation

struct DeviceInfoItem: Identifiable {
    let id = UUID()
    let title: String
    let value: String
    let systemImage: String
}

struct DeviceInfoSection: Identifiable {
    let id = UUID()
    let title: String
    let systemImage: String
    let items: [DeviceInfoItem]
}
