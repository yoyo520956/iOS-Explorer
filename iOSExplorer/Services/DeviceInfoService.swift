import Foundation
import UIKit
import CoreMotion
import LocalAuthentication
import AVFoundation
import CoreTelephony
import CoreBluetooth
import CoreNFC
import NearbyInteraction
#if canImport(Darwin)
import Darwin
#endif

/// 机型档案：营销名 / 芯片 / 屏幕尺寸等无法从公开 API 直接读到的数据，按机型标识符映射。
struct DeviceProfile {
    let marketing: String
    let chip: String
    let inches: Double?
    let ppi: Int?
    let lidar: Bool
}

enum DeviceInfoService {
    // MARK: - 机型标识与映射表

    static var machineIdentifier: String {
        if let s = sysctlString("hw.machine"), !s.isEmpty { return s }
        var systemInfo = utsname()
        uname(&systemInfo)
        let mirror = Mirror(reflecting: systemInfo.machine)
        let identifier = mirror.children.reduce("") { partial, element in
            guard let value = element.value as? Int8, value != 0 else { return partial }
            return partial + String(UnicodeScalar(UInt8(value)))
        }
        return identifier.isEmpty ? "未知" : identifier
    }

    static let profiles: [String: DeviceProfile] = [
        // iPhone 12 系列（A14）
        "iPhone13,1": .init(marketing: "iPhone 12 mini", chip: "A14 仿生", inches: 5.4, ppi: 476, lidar: false),
        "iPhone13,2": .init(marketing: "iPhone 12", chip: "A14 仿生", inches: 6.1, ppi: 460, lidar: false),
        "iPhone13,3": .init(marketing: "iPhone 12 Pro", chip: "A14 仿生", inches: 6.1, ppi: 460, lidar: true),
        "iPhone13,4": .init(marketing: "iPhone 12 Pro Max", chip: "A14 仿生", inches: 6.7, ppi: 458, lidar: true),
        // iPhone 13 系列与 SE（第 3 代）（A15）
        "iPhone14,4": .init(marketing: "iPhone 13 mini", chip: "A15 仿生", inches: 5.4, ppi: 476, lidar: false),
        "iPhone14,5": .init(marketing: "iPhone 13", chip: "A15 仿生", inches: 6.1, ppi: 460, lidar: false),
        "iPhone14,2": .init(marketing: "iPhone 13 Pro", chip: "A15 仿生", inches: 6.1, ppi: 460, lidar: true),
        "iPhone14,3": .init(marketing: "iPhone 13 Pro Max", chip: "A15 仿生", inches: 6.7, ppi: 458, lidar: true),
        "iPhone14,6": .init(marketing: "iPhone SE（第 3 代）", chip: "A15 仿生", inches: 4.7, ppi: 326, lidar: false),
        // iPhone 14 系列
        "iPhone14,7": .init(marketing: "iPhone 14", chip: "A15 仿生", inches: 6.1, ppi: 460, lidar: false),
        "iPhone14,8": .init(marketing: "iPhone 14 Plus", chip: "A15 仿生", inches: 6.7, ppi: 458, lidar: false),
        "iPhone15,2": .init(marketing: "iPhone 14 Pro", chip: "A16 仿生", inches: 6.1, ppi: 460, lidar: true),
        "iPhone15,3": .init(marketing: "iPhone 14 Pro Max", chip: "A16 仿生", inches: 6.7, ppi: 460, lidar: true),
        // iPhone 15 系列
        "iPhone15,4": .init(marketing: "iPhone 15", chip: "A16 仿生", inches: 6.1, ppi: 461, lidar: false),
        "iPhone15,5": .init(marketing: "iPhone 15 Plus", chip: "A16 仿生", inches: 6.7, ppi: 460, lidar: false),
        "iPhone16,1": .init(marketing: "iPhone 15 Pro", chip: "A17 Pro", inches: 6.1, ppi: 460, lidar: true),
        "iPhone16,2": .init(marketing: "iPhone 15 Pro Max", chip: "A17 Pro", inches: 6.7, ppi: 460, lidar: true),
        // iPhone 16 系列
        "iPhone17,5": .init(marketing: "iPhone 16e", chip: "A18", inches: 6.1, ppi: 460, lidar: false),
        "iPhone17,3": .init(marketing: "iPhone 16", chip: "A18", inches: 6.1, ppi: 460, lidar: false),
        "iPhone17,4": .init(marketing: "iPhone 16 Plus", chip: "A18", inches: 6.7, ppi: 460, lidar: false),
        "iPhone17,1": .init(marketing: "iPhone 16 Pro", chip: "A18 Pro", inches: 6.3, ppi: 460, lidar: true),
        "iPhone17,2": .init(marketing: "iPhone 16 Pro Max", chip: "A18 Pro", inches: 6.9, ppi: 460, lidar: true),
        // iPhone 17 系列
        "iPhone18,3": .init(marketing: "iPhone 17", chip: "A19", inches: 6.3, ppi: 460, lidar: false),
        "iPhone18,4": .init(marketing: "iPhone Air", chip: "A19 Pro", inches: 6.5, ppi: 460, lidar: false),
        "iPhone18,1": .init(marketing: "iPhone 17 Pro", chip: "A19 Pro", inches: 6.3, ppi: 460, lidar: true),
        "iPhone18,2": .init(marketing: "iPhone 17 Pro Max", chip: "A19 Pro", inches: 6.9, ppi: 460, lidar: true),
    ]

    static var profile: DeviceProfile? { profiles[machineIdentifier] }

    static var isSimulator: Bool {
        machineIdentifier == "x86_64" || machineIdentifier == "arm64" || ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"] != nil
    }

    static var marketingName: String {
        if isSimulator { return "模拟器（\(machineIdentifier)）" }
        return profile?.marketing ?? "未收录机型（\(machineIdentifier)）"
    }

    // MARK: - sysctl 辅助

    static func sysctlString(_ name: String) -> String? {
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var buf = [CChar](repeating: 0, count: size)
        guard sysctlbyname(name, &buf, &size, nil, 0) == 0 else { return nil }
        let s = String(cString: buf)
        return s.isEmpty ? nil : s
    }

    /// 兼容 4 / 8 字节返回值的 sysctl 整数读取（小端序）。
    static func sysctlInt(_ name: String) -> Int64? {
        var size = 8
        var buf = [UInt8](repeating: 0, count: 8)
        guard sysctlbyname(name, &buf, &size, nil, 0) == 0, size >= 4 else { return nil }
        var v: UInt64 = 0
        for i in 0..<min(size, 8) { v |= UInt64(buf[i]) << UInt64(8 * i) }
        return Int64(bitPattern: v)
    }

    // MARK: - 存储 / 内存

    static var totalStorage: Int64 {
        (try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory()))?[.systemSize] as? Int64 ?? 0
    }
    static var freeStorage: Int64 {
        (try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory()))?[.systemFreeSize] as? Int64 ?? 0
    }
    static var importantFreeStorage: Int64? {
        guard let url = try? FileManager.default.url(for: .documentDirectory, in: .userDomainMask, appropriateFor: nil, create: false),
              let v = try? url.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]),
              let cap = v.volumeAvailableCapacityForImportantUsage else { return nil }
        return cap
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

    static var freeMemoryBytes: Int64 {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &stats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return 0 }
        var pageSize: vm_size_t = 0
        host_page_size(mach_host_self(), &pageSize)
        let page = Int64(pageSize > 0 ? pageSize : 16384)
        return (Int64(stats.free_count) + Int64(stats.inactive_count)) * page
    }

    // MARK: - 网络接口

    struct NetInterface {
        let name: String
        let family: String
        let address: String
        let netmask: String?
    }

    static func netInterfaces() -> [NetInterface] {
        var result: [NetInterface] = []
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else { return [] }
        defer { freeifaddrs(ifaddr) }
        for ptr in sequence(first: first, next: { $0.pointee.ifa_next }) {
            let flags = Int32(ptr.pointee.ifa_flags)
            guard (flags & IFF_UP) == IFF_UP, (flags & IFF_LOOPBACK) == 0 else { continue }
            guard let addr = ptr.pointee.ifa_addr else { continue }
            let family = addr.pointee.sa_family
            guard family == UInt8(AF_INET) || family == UInt8(AF_INET6) else { continue }
            func string(from sa: UnsafePointer<sockaddr>) -> String {
                var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                getnameinfo(sa, socklen_t(sa.pointee.sa_len), &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST)
                return String(validatingUTF8: host) ?? ""
            }
            let ip = string(from: addr)
            guard !ip.isEmpty else { continue }
            var mask: String? = nil
            if family == UInt8(AF_INET), let m = ptr.pointee.ifa_netmask {
                let s = string(from: m)
                mask = s.isEmpty ? nil : s
            }
            result.append(NetInterface(name: String(cString: ptr.pointee.ifa_name),
                                         family: family == UInt8(AF_INET) ? "IPv4" : "IPv6",
                                         address: ip, netmask: mask))
        }
        // Wi-Fi（en0）排前面，其次蜂窝（pdp_ip*）
        return result.sorted { a, b in
            func rank(_ n: String) -> Int { n == "en0" ? 0 : (n.hasPrefix("pdp_ip") ? 1 : 2) }
            return rank(a.name) < rank(b.name)
        }
    }

    static func radioTechnologyName(_ raw: String?) -> String {
        switch raw {
        case "CTRadioAccessTechnologyNR": return "5G NR"
        case "CTRadioAccessTechnologyNRNSA": return "5G NR NSA（非独立组网）"
        case "CTRadioAccessTechnologyLTE": return "4G LTE"
        case "CTRadioAccessTechnologyWCDMA": return "3G WCDMA"
        case "CTRadioAccessTechnologyHSDPA": return "3G HSDPA"
        case "CTRadioAccessTechnologyHSUPA": return "3G HSUPA"
        case "CTRadioAccessTechnologyCDMAEVDORev0", "CTRadioAccessTechnologyCDMAEVDORevA", "CTRadioAccessTechnologyCDMAEVDORevB": return "3G CDMA EV-DO"
        case "CTRadioAccessTechnologyCDMA1x": return "2G CDMA 1x"
        case "CTRadioAccessTechnologyGPRS": return "2G GPRS"
        case "CTRadioAccessTechnologyEdge": return "2.5G EDGE"
        case "CTRadioAccessTechnologyeHRPD": return "3G eHRPD"
        case nil: return "无蜂窝网络或系统未提供"
        default: return raw ?? "未知"
        }
    }

    static func interfaceDisplayName(_ name: String) -> String {
        if name == "en0" { return "无线局域网（Wi-Fi）" }
        if name.hasPrefix("pdp_ip") { return "蜂窝数据" }
        if name.hasPrefix("en") { return "以太网 / 热点接口（\(name)）" }
        return "接口 \(name)"
    }

    // MARK: - 相机硬件（仅参数展示）

    static var cameraDevices: [AVCaptureDevice] {
        AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInWideAngleCamera, .builtInTelephotoCamera, .builtInUltraWideCamera,
                          .builtInTrueDepthCamera, .builtInDualCamera, .builtInDualWideCamera,
                          .builtInTripleCamera, .builtInLiDARDepthCamera],
            mediaType: .video, position: .unspecified).devices
    }

    static func maxPhotoDimensions(of device: AVCaptureDevice) -> (width: Int32, height: Int32) {
        var best: (Int32, Int32) = (0, 0)
        var bestArea: Int64 = 0
        for format in device.formats {
            let d = CMVideoFormatDescriptionGetDimensions(format.formatDescription)
            let area = Int64(d.width) * Int64(d.height)
            if area > bestArea { bestArea = area; best = (d.width, d.height) }
        }
        if bestArea == 0 {
            let d = CMVideoFormatDescriptionGetDimensions(device.activeFormat.formatDescription)
            best = (d.width, d.height)
        }
        return best
    }

    // MARK: - 全部信息分组

    static func allSections() -> [DeviceInfoSection] {
        let device = UIDevice.current
        device.isBatteryMonitoringEnabled = true
        let screen = UIScreen.main
        let bounds = screen.bounds
        let native = screen.nativeBounds
        let totalMem = ProcessInfo.processInfo.physicalMemory
        let telephony = CTTelephonyNetworkInfo()
        let carrier = telephony.serviceSubscriberCellularProviders?.values.first
        let radioRaw = telephony.serviceCurrentRadioAccessTechnology?.values.first
        let motion = CMMotionManager()
        let la = LAContext()
        var laError: NSError?
        let canBio = la.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &laError)
        let bioName: String = switch la.biometryType {
        case .faceID: "面容 ID（Face ID）"
        case .touchID: "触控 ID（Touch ID）"
        case .opticID: "Optic ID"
        case .none: "无（或未录入）"
        @unknown default: "未知类型"
        }

        let cameras = cameraDevices
        var cameraItems: [DeviceInfoItem] = [
            .init(title: "摄像头数量", value: "\(cameras.count) 个（含组合镜头设备）", systemImage: "camera.aperture"),
        ]
        cameraItems += cameras.map { dev -> DeviceInfoItem in
            let d = maxPhotoDimensions(of: dev)
            let pos = dev.position == .front ? "前置" : dev.position == .back ? "后置" : "其他"
            return DeviceInfoItem(title: dev.localizedName,
                value: "\(pos) · 最大分辨率约 \(d.width)×\(d.height)",
                systemImage: "camera")
        }
        if cameras.isEmpty {
            cameraItems = [.init(title: "摄像头设备", value: "未检测到（模拟器或无相机硬件）", systemImage: "camera.slash")]
        }
        let hasFlash = cameras.contains { $0.hasFlash }
        let supports4K = cameras.contains { maxPhotoDimensions(of: $0).width >= 3840 }
        cameraItems.append(.init(title: "闪光灯", value: cameras.isEmpty ? "未检测到" : (hasFlash ? "有" : "无"), systemImage: "bolt.fill"))
        cameraItems.append(.init(title: "4K 视频录制", value: cameras.isEmpty ? "未检测到" : (supports4K ? "支持（镜头最大分辨率达 4K 级别）" : "不支持"), systemImage: "4k.tv"))
        let lidarDetected = cameras.contains { $0.deviceType == .builtInLiDARDepthCamera }

        let interfaces = netInterfaces()
        var networkItems: [DeviceInfoItem] = []
        if interfaces.isEmpty {
            networkItems.append(.init(title: "IP 地址", value: "未获取到（未连接网络）", systemImage: "network.slash"))
        } else {
            for iface in interfaces {
                networkItems.append(.init(title: "\(interfaceDisplayName(iface.name)) · \(iface.family)",
                                          value: iface.address, systemImage: iface.family == "IPv4" ? "network" : "network.badge.shield.half.filled"))
                if let mask = iface.netmask, iface.name == "en0" {
                    networkItems.append(.init(title: "子网掩码（Wi-Fi）", value: mask, systemImage: "rectangle.split.3x3"))
                }
            }
        }
        let mccMnc = [carrier?.mobileCountryCode, carrier?.mobileNetworkCode].compactMap { $0 }.joined(separator: " / ")
        networkItems += [
            .init(title: "运营商", value: carrier?.carrierName ?? "无 SIM 卡或系统未提供（iOS 16 起运营商信息受限）", systemImage: "antenna.radiowaves.left.and.right"),
            .init(title: "网络制式", value: radioTechnologyName(radioRaw), systemImage: "waveform.path.ecg"),
            .init(title: "移动国家码 / 网络码", value: mccMnc.isEmpty ? "不可用" : mccMnc, systemImage: "simcard"),
            .init(title: "运营商 VoIP 支持", value: carrier == nil ? "不可用（无运营商信息）" : (carrier!.allowsVOIP ? "支持" : "不支持"), systemImage: "phone.bubble"),
            .init(title: "主机名", value: ProcessInfo.processInfo.hostName, systemImage: "server.rack"),
        ]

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

        let uptime = ProcessInfo.processInfo.systemUptime
        let bootDate = Date(timeIntervalSinceNow: -uptime)
        let dateFmt = DateFormatter()
        dateFmt.locale = Locale(identifier: "zh_CN")
        dateFmt.dateFormat = "yyyy年M月d日 HH:mm:ss"
        let uptimeText: String = {
            let total = Int(uptime)
            let d = total / 86400, h = (total % 86400) / 3600, m = (total % 3600) / 60
            return d > 0 ? "\(d) 天 \(h) 小时 \(m) 分钟" : "\(h) 小时 \(m) 分钟"
        }()

        var cpuItems: [DeviceInfoItem] = [
            .init(title: "芯片", value: profile?.chip ?? "未收录（机型 \(machineIdentifier)）", systemImage: "cpu"),
            .init(title: "CPU 核心数", value: "\(ProcessInfo.processInfo.processorCount) 核", systemImage: "cpu.fill"),
            .init(title: "当前活跃核心数", value: "\(ProcessInfo.processInfo.activeProcessorCount) 核", systemImage: "waveform"),
            .init(title: "处理器架构", value: "arm64（Apple 芯片架构）", systemImage: "memorychip"),
            .init(title: "机器字长", value: "\(MemoryLayout<UnsafeRawPointer>.size * 8) 位", systemImage: "ruler"),
        ]
        let l1i = sysctlInt("hw.l1icachesize")
        let l1d = sysctlInt("hw.l1dcachesize")
        if l1i != nil || l1d != nil {
            let parts = [l1i.map { "指令 \(AppFormatters.bytes($0))" }, l1d.map { "数据 \(AppFormatters.bytes($0))" }].compactMap { $0 }
            cpuItems.append(.init(title: "一级缓存（L1）", value: parts.joined(separator: " · "), systemImage: "square.stack.3d.up"))
        }
        if let l2 = sysctlInt("hw.l2cachesize") {
            cpuItems.append(.init(title: "二级缓存（L2）", value: AppFormatters.bytes(l2), systemImage: "square.stack.3d.up.fill"))
        }
        if let l3 = sysctlInt("hw.l3cachesize"), l3 > 0 {
            cpuItems.append(.init(title: "三级缓存（L3）", value: AppFormatters.bytes(l3), systemImage: "square.stack.3d.down.right"))
        }
        if let brand = sysctlString("machdep.cpu.brand_string") {
            cpuItems.append(.init(title: "处理器品牌字符串", value: brand, systemImage: "textformat"))
        }

        let bluetoothAuth: String = switch CBManager.authorization {
        case .allowedAlways: "已授权"
        case .denied: "已拒绝"
        case .restricted: "受限制"
        case .notDetermined: "未授权（本应用不主动申请）"
        @unknown default: "未知"
        }

        return [
            DeviceInfoSection(title: "设备", systemImage: "iphone", items: [
                .init(title: "机型（营销名）", value: marketingName, systemImage: "iphone.gen3"),
                .init(title: "机型标识符", value: machineIdentifier, systemImage: "number"),
                .init(title: "设备名称", value: device.name, systemImage: "tag"),
                .init(title: "设备类型", value: device.userInterfaceIdiom == .pad ? "iPad" : device.userInterfaceIdiom == .phone ? "iPhone" : "\(device.model)", systemImage: "apps.iphone"),
                .init(title: "设备型号（系统）", value: device.model, systemImage: "iphone"),
                .init(title: "系统名称", value: device.systemName, systemImage: "gear"),
                .init(title: "系统版本", value: device.systemVersion, systemImage: "info.circle"),
                .init(title: "供应商标识（IDFV）", value: device.identifierForVendor?.uuidString ?? "不可用", systemImage: "person.badge.key"),
                .init(title: "机身销售型号（A 编号）", value: "系统未开放；UDID 同样未开放。A 编号刻印于机身/包装，也可在系统「设置 > 通用 > 关于本机」查看", systemImage: "lock.shield"),
            ]),
            DeviceInfoSection(title: "屏幕", systemImage: "display", items: [
                .init(title: "像素分辨率", value: "\(Int(native.width)) × \(Int(native.height)) 像素", systemImage: "rectangle.expand.vertical"),
                .init(title: "逻辑分辨率", value: "\(Int(bounds.width)) × \(Int(bounds.height)) 点（pt）", systemImage: "rectangle"),
                .init(title: "缩放系数", value: String(format: "@%.1fx", screen.scale), systemImage: "magnifyingglass"),
                .init(title: "对角线尺寸", value: profile?.inches.map { String(format: "%.1f 英寸", $0) } ?? "未收录（机型 \(machineIdentifier)）", systemImage: "arrow.up.left.and.arrow.down.right"),
                .init(title: "像素密度（PPI）", value: profile?.ppi.map { "\($0) ppi" } ?? "未收录（机型 \(machineIdentifier)）", systemImage: "grid"),
                .init(title: "当前亮度", value: String(format: "%.0f%%", screen.brightness * 100), systemImage: "sun.max"),
                .init(title: "最大刷新率", value: "\(screen.maximumFramesPerSecond) Hz\(screen.maximumFramesPerSecond >= 120 ? "（支持 ProMotion 高刷新率）" : "")", systemImage: "waveform.path"),
                .init(title: "广色域（P3）", value: screen.traitCollection.displayGamut == .P3 ? "支持显示 P3 广色域" : "sRGB 色域", systemImage: "paintpalette"),
                .init(title: "原彩显示", value: "系统未开放原彩开关状态，请在系统「设置 > 显示与亮度」中查看", systemImage: "sun.and.horizon"),
            ]),
            DeviceInfoSection(title: "处理器", systemImage: "cpu", items: cpuItems),
            DeviceInfoSection(title: "内存", systemImage: "memorychip", items: [
                .init(title: "总物理内存", value: AppFormatters.bytes(Int64(totalMem)), systemImage: "memorychip.fill"),
                .init(title: "当前可用内存", value: freeMemoryBytes > 0 ? AppFormatters.bytes(freeMemoryBytes) : "未知", systemImage: "chart.bar"),
                .init(title: "本应用已用内存", value: usedMemoryBytes > 0 ? AppFormatters.bytes(usedMemoryBytes) : "未知", systemImage: "app.badge"),
                .init(title: "应用可用内存上限", value: os_proc_available_memory() > 0 ? AppFormatters.bytes(Int64(os_proc_available_memory())) : "未知", systemImage: "gauge.with.dots.needle.67percent"),
                .init(title: "内存页大小", value: sysctlInt("hw.pagesize").map { "\($0) 字节" } ?? "未知", systemImage: "square.grid.2x2"),
            ]),
            DeviceInfoSection(title: "存储空间", systemImage: "internaldrive", items: [
                .init(title: "总容量", value: AppFormatters.bytes(totalStorage), systemImage: "internaldrive"),
                .init(title: "可用容量", value: AppFormatters.bytes(freeStorage), systemImage: "internaldrive.fill"),
                .init(title: "重要可用容量", value: importantFreeStorage.map { AppFormatters.bytes($0) } ?? "未知", systemImage: "checkmark.shield"),
                .init(title: "已用容量", value: AppFormatters.bytes(max(0, totalStorage - freeStorage)), systemImage: "chart.pie"),
            ]),
            DeviceInfoSection(title: "电池", systemImage: "battery.100", items: [
                .init(title: "电量", value: batteryLevel, systemImage: "battery.75"),
                .init(title: "充电状态", value: batteryState, systemImage: "bolt"),
                .init(title: "低电量模式", value: ProcessInfo.processInfo.isLowPowerModeEnabled ? "已开启" : "未开启", systemImage: "leaf"),
                .init(title: "设备热状态", value: thermal, systemImage: "thermometer.medium"),
                .init(title: "电池健康度", value: "系统未开放，公开 API 无法获取，请在系统「设置 > 电池 > 电池健康」查看", systemImage: "heart.slash"),
                .init(title: "电池循环次数", value: "系统未开放，公开 API 无法获取", systemImage: "arrow.2.squarepath"),
                .init(title: "电池温度", value: "系统未开放，公开 API 无法获取", systemImage: "thermometer.slash"),
            ]),
            DeviceInfoSection(title: "网络", systemImage: "wifi", items: networkItems),
            DeviceInfoSection(title: "传感器与生物识别", systemImage: "sensor.tag.radiowaves.forward", items: [
                .init(title: "生物识别类型", value: bioName, systemImage: "faceid"),
                .init(title: "生物识别可用", value: canBio ? "可用（已录入）" : "不可用或未录入", systemImage: "lock.open"),
                .init(title: "加速度计", value: motion.isAccelerometerAvailable ? "可用" : "不可用", systemImage: "move.3d"),
                .init(title: "陀螺仪", value: motion.isGyroAvailable ? "可用" : "不可用", systemImage: "gyroscope"),
                .init(title: "磁力计", value: motion.isMagnetometerAvailable ? "可用" : "不可用", systemImage: "compass.drawing"),
                .init(title: "气压计", value: CMAltimeter.isRelativeAltitudeAvailable() ? "可用" : "不可用", systemImage: "gauge"),
                .init(title: "设备运动数据", value: motion.isDeviceMotionAvailable ? "可用" : "不可用", systemImage: "figure.walk.motion"),
                .init(title: "计步器", value: CMPedometer.isStepCountingAvailable() ? "可用" : "不可用", systemImage: "figure.walk"),
                .init(title: "激光雷达（LiDAR）", value: lidarDetected ? "有（已检测到 LiDAR 深度镜头）" : (profile?.lidar == true ? "有（按机型档案）" : "无"), systemImage: "laser.burst"),
                .init(title: "超宽带（UWB）", value: NISession.isSupported ? "支持（U1/U2 芯片）" : "不支持", systemImage: "radiowaves.right"),
                .init(title: "距离传感器", value: "系统未开放独立查询接口（通话贴耳熄屏由系统管理）", systemImage: "sensor.tag.radiowaves.forward.slash"),
                .init(title: "环境光传感器", value: "系统未开放，公开 API 无法获取原始读数", systemImage: "lightbulb.slash"),
            ]),
            DeviceInfoSection(title: "相机硬件", systemImage: "camera", items: cameraItems),
            DeviceInfoSection(title: "系统与辅助功能", systemImage: "gearshape.2", items: [
                .init(title: "开机时间", value: dateFmt.string(from: bootDate), systemImage: "power"),
                .init(title: "已运行时长", value: uptimeText, systemImage: "timer"),
                .init(title: "时区", value: TimeZone.current.identifier, systemImage: "clock"),
                .init(title: "首选语言", value: Locale.preferredLanguages.first ?? "未知", systemImage: "character.bubble"),
                .init(title: "语言与地区", value: Locale.current.identifier, systemImage: "globe"),
                .init(title: "日历", value: (Locale.current.calendar?.identifier).map { "\($0)" } ?? "未知", systemImage: "calendar"),
                .init(title: "旁白（VoiceOver）", value: UIAccessibility.isVoiceOverRunning ? "正在运行" : "未运行", systemImage: "eye"),
                .init(title: "减弱动态效果", value: UIAccessibility.isReduceMotionEnabled ? "已开启" : "未开启", systemImage: "accessibility"),
                .init(title: "降低透明度", value: UIAccessibility.isReduceTransparencyEnabled ? "已开启" : "未开启", systemImage: "square.on.square"),
                .init(title: "粗体文字", value: UIAccessibility.isBoldTextEnabled ? "已开启" : "未开启", systemImage: "bold"),
                .init(title: "智能反转", value: UIAccessibility.isInvertColorsEnabled ? "已开启" : "未开启", systemImage: "circle.lefthalf.filled"),
                .init(title: "深色模式", value: screen.traitCollection.userInterfaceStyle == .dark ? "已开启" : "未开启 / 跟随系统", systemImage: "moon"),
            ]),
            DeviceInfoSection(title: "其他能力", systemImage: "ellipsis.circle", items: [
                .init(title: "蓝牙授权状态", value: bluetoothAuth, systemImage: "wave.3.right"),
                .init(title: "蓝牙电源状态", value: "系统未开放免授权同步查询；需授权蓝牙后由蓝牙框架回调提供，本应用不主动申请", systemImage: "bolt.horizontal"),
                .init(title: "NFC（NDEF 读取）", value: NFCNDEFReaderSession.readingAvailable ? "支持" : "不支持", systemImage: "wave.3.left"),
                .init(title: "多点触控", value: "支持", systemImage: "hand.tap"),
            ]),
        ]
    }
}
