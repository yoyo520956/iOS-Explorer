import Foundation
import UIKit
import CoreMotion
import LocalAuthentication
import AVFoundation
import CoreTelephony
#if canImport(Darwin)
import Darwin
#endif

enum DeviceInfoService {
    static var machineIdentifier: String {
        var systemInfo = utsname()
        uname(&systemInfo)
        let mirror = Mirror(reflecting: systemInfo.machine)
        let identifier = mirror.children.reduce("") { partial, element in
            guard let value = element.value as? Int8, value != 0 else { return partial }
            return partial + String(UnicodeScalar(UInt8(value)))
        }
        return identifier.isEmpty ? "未知" : identifier
    }

    static var totalStorage: Int64 {
        (try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory()))?[.systemSize] as? Int64 ?? 0
    }
    static var freeStorage: Int64 {
        if let url = try? FileManager.default.url(for: .documentDirectory, in: .userDomainMask, appropriateFor: nil, create: false),
           let v = try? url.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]),
           let cap = v.volumeAvailableCapacityForImportantUsage { return cap }
        return (try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory()))?[.systemFreeSize] as? Int64 ?? 0
    }

    static var usedMemoryBytes: Int64 {
        var info = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &count)
            }
        }
        return result == KERN_SUCCESS ? Int64(info.resident_size) : 0
    }

    static func ipAddresses() -> [(interface: String, address: String)] {
        var result: [(String, String)] = []
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else { return [] }
        defer { freeifaddrs(ifaddr) }
        for ptr in sequence(first: first, next: { $0.pointee.ifa_next }) {
            let flags = Int32(ptr.pointee.ifa_flags)
            guard (flags & IFF_UP) == IFF_UP, (flags & IFF_LOOPBACK) == 0 else { continue }
            guard let addr = ptr.pointee.ifa_addr, addr.pointee.sa_family == UInt8(AF_INET) else { continue }
            var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            getnameinfo(addr, socklen_t(addr.pointee.sa_len), &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST)
            let name = String(cString: ptr.pointee.ifa_name)
            let ip = String(validatingUTF8: host) ?? ""
            if !ip.isEmpty { result.append((name, ip)) }
        }
        return result
    }

    static func allSections() -> [DeviceInfoSection] {
        let device = UIDevice.current
        device.isBatteryMonitoringEnabled = true
        let screen = UIScreen.main
        let bounds = screen.bounds
        let native = screen.nativeBounds
        let totalMem = ProcessInfo.processInfo.physicalMemory
        let carrier = CTTelephonyNetworkInfo().serviceSubscriberCellularProviders?.values.first
        let motion = CMMotionManager()
        let la = LAContext()
        var laError: NSError?
        let canBio = la.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &laError)
        let bioName: String = switch la.biometryType {
        case .faceID: "面容 ID（Face ID）可用"
        case .touchID: "触控 ID（Touch ID）可用"
        case .opticID: "Optic ID 可用"
        case .none: "无生物识别或未设置"
        @unknown default: "未知类型"
        }
        let cameras = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInWideAngleCamera, .builtInTelephotoCamera, .builtInUltraWideCamera, .builtInTrueDepthCamera, .builtInDualCamera, .builtInDualWideCamera, .builtInTripleCamera, .builtInLiDARDepthCamera],
            mediaType: .video, position: .unspecified).devices
        var cameraItems = cameras.map { dev -> DeviceInfoItem in
            let dims = CMVideoFormatDescriptionGetDimensions(dev.activeFormat.formatDescription)
            return DeviceInfoItem(title: dev.localizedName,
                value: "位置：\(dev.position == .front ? "前置" : dev.position == .back ? "后置" : "其他") · 最大分辨率约 \(dims.width)×\(dims.height)",
                systemImage: "camera")
        }
        if cameraItems.isEmpty { cameraItems = [DeviceInfoItem(title: "摄像头设备", value: "未检测到（模拟器或无相机硬件）", systemImage: "camera.slash")] }

        let ips = ipAddresses()
        let ipItems = ips.isEmpty
            ? [DeviceInfoItem(title: "IP 地址", value: "未获取到（未连接网络）", systemImage: "network")]
            : ips.map { DeviceInfoItem(title: $0.interface == "en0" ? "无线局域网（Wi-Fi）· \($0.interface)" : "网络接口 · \($0.interface)", value: $0.address, systemImage: "network") }

        let batteryLevel = device.batteryLevel >= 0 ? "\(Int(device.batteryLevel * 100))%" : "未知（模拟器）"
        let batteryState: String = switch device.batteryState {
        case .charging: "正在充电"
        case .full: "已充满"
        case .unplugged: "未连接电源"
        default: "未知"
        }
        let thermal: String = switch ProcessInfo.processInfo.thermalState {
        case .nominal: "正常"
        case .fair: "略热"
        case .serious: "较热（系统可能降频）"
        case .critical: "过热（请冷却设备）"
        @unknown default: "未知"
        }
        let arch = "arm64（Apple 芯片架构）"

        return [
            DeviceInfoSection(title: "设备", systemImage: "iphone", items: [
                .init(title: "设备名称", value: device.name, systemImage: "tag"),
                .init(title: "机型标识符", value: machineIdentifier, systemImage: "number"),
                .init(title: "设备型号", value: device.model, systemImage: "iphone"),
                .init(title: "系统名称", value: device.systemName, systemImage: "gear"),
                .init(title: "系统版本", value: device.systemVersion, systemImage: "info.circle"),
                .init(title: "设备唯一标识", value: "系统未开放真实 UDID；应用只能获取随机供应商标识，卸载重装可能变化", systemImage: "lock.shield"),
                .init(title: "供应商标识（IDFV）", value: device.identifierForVendor?.uuidString ?? "不可用", systemImage: "person.badge.key"),
                .init(title: "当前语言", value: Locale.preferredLanguages.first ?? "未知", systemImage: "character.bubble"),
                .init(title: "时区", value: TimeZone.current.identifier, systemImage: "clock"),
            ]),
            DeviceInfoSection(title: "屏幕", systemImage: "display", items: [
                .init(title: "逻辑分辨率", value: "\(Int(bounds.width)) × \(Int(bounds.height)) 点", systemImage: "rectangle"),
                .init(title: "物理分辨率", value: "\(Int(native.width)) × \(Int(native.height)) 像素", systemImage: "rectangle.expand.vertical"),
                .init(title: "缩放因子", value: String(format: "@%.1fx", screen.scale), systemImage: "magnifyingglass"),
                .init(title: "当前亮度", value: String(format: "%.0f%%", screen.brightness * 100), systemImage: "sun.max"),
                .init(title: "最大刷新率", value: "\(screen.maximumFramesPerSecond) Hz\(screen.maximumFramesPerSecond >= 120 ? "（支持 ProMotion 高刷新率）" : "")", systemImage: "waveform.path"),
                .init(title: "广色域（P3）", value: screen.traitCollection.displayGamut == .P3 ? "支持显示 P3 广色域" : "sRGB 色域", systemImage: "paintpalette"),
                .init(title: "原彩显示", value: "系统未向应用开放原彩开关状态，请在系统「设置 > 显示与亮度」中查看", systemImage: "sun.and.horizon"),
            ]),
            DeviceInfoSection(title: "处理器与内存", systemImage: "cpu", items: [
                .init(title: "处理器核心数", value: "\(ProcessInfo.processInfo.processorCount) 核", systemImage: "cpu"),
                .init(title: "当前活跃核心数", value: "\(ProcessInfo.processInfo.activeProcessorCount) 核", systemImage: "cpu.fill"),
                .init(title: "处理器架构", value: arch, systemImage: "memorychip"),
                .init(title: "总物理内存", value: AppFormatters.bytes(Int64(totalMem)), systemImage: "memorychip.fill"),
                .init(title: "本应用当前占用内存", value: usedMemoryBytes > 0 ? AppFormatters.bytes(usedMemoryBytes) : "未知", systemImage: "chart.bar"),
                .init(title: "系统运行时间", value: String(format: "%.1f 小时", ProcessInfo.processInfo.systemUptime / 3600), systemImage: "timer"),
            ]),
            DeviceInfoSection(title: "存储空间", systemImage: "internaldrive", items: [
                .init(title: "总容量", value: AppFormatters.bytes(totalStorage), systemImage: "internaldrive"),
                .init(title: "可用容量", value: AppFormatters.bytes(freeStorage), systemImage: "internaldrive.fill"),
                .init(title: "已用容量", value: AppFormatters.bytes(max(0, totalStorage - freeStorage)), systemImage: "chart.pie"),
            ]),
            DeviceInfoSection(title: "电池", systemImage: "battery.100", items: [
                .init(title: "电量", value: batteryLevel, systemImage: "battery.75"),
                .init(title: "充电状态", value: batteryState, systemImage: "bolt"),
                .init(title: "低电量模式", value: ProcessInfo.processInfo.isLowPowerModeEnabled ? "已开启" : "未开启", systemImage: "leaf"),
                .init(title: "设备热状态", value: thermal, systemImage: "thermometer.medium"),
                .init(title: "电池温度", value: "系统未开放电池温度等数据，公开 API 无法获取", systemImage: "thermometer.slash"),
            ]),
            DeviceInfoSection(title: "网络", systemImage: "wifi", items: ipItems + [
                .init(title: "运营商", value: carrier?.carrierName ?? "无 SIM 卡或系统未提供（iOS 16 起运营商信息受限）", systemImage: "antenna.radiowaves.left.and.right"),
                .init(title: "移动网络代码", value: [carrier?.mobileCountryCode, carrier?.mobileNetworkCode].compactMap { $0 }.joined(separator: " / ").isEmpty ? "不可用" : [carrier?.mobileCountryCode, carrier?.mobileNetworkCode].compactMap { $0 }.joined(separator: " / "), systemImage: "simcard"),
                .init(title: "主机名", value: ProcessInfo.processInfo.hostName, systemImage: "server.rack"),
            ]),
            DeviceInfoSection(title: "传感器与生物识别", systemImage: "sensor.tag.radiowaves.forward", items: [
                .init(title: "生物识别", value: canBio ? bioName : "不可用或未录入（\(bioName)）", systemImage: "faceid"),
                .init(title: "陀螺仪", value: motion.isGyroAvailable ? "可用" : "不可用", systemImage: "gyroscope"),
                .init(title: "加速度计", value: motion.isAccelerometerAvailable ? "可用" : "不可用", systemImage: "move.3d"),
                .init(title: "磁力计", value: motion.isMagnetometerAvailable ? "可用" : "不可用", systemImage: "compass.drawing"),
                .init(title: "设备运动数据", value: motion.isDeviceMotionAvailable ? "可用" : "不可用", systemImage: "figure.walk.motion"),
            ]),
            DeviceInfoSection(title: "相机硬件", systemImage: "camera", items: cameraItems),
            DeviceInfoSection(title: "其他能力", systemImage: "ellipsis.circle", items: [
                .init(title: "蓝牙", value: "蓝牙状态需授权后由系统蓝牙框架提供，未授权时不主动申请；可在系统设置中管理", systemImage: "wave.3.right"),
                .init(title: "多点触控", value: "支持", systemImage: "hand.tap"),
                .init(title: "辅助功能 · 减弱动态效果", value: UIAccessibility.isReduceMotionEnabled ? "已开启" : "未开启", systemImage: "accessibility"),
                .init(title: "辅助功能 · 粗体文字", value: UIAccessibility.isBoldTextEnabled ? "已开启" : "未开启", systemImage: "bold"),
                .init(title: "深色模式", value: screen.traitCollection.userInterfaceStyle == .dark ? "已开启" : "未开启 / 跟随系统", systemImage: "moon"),
            ]),
        ]
    }
}
