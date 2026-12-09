# iOS 探索者

> 一款只做一件事的 iOS 应用：**查看手机的全部硬件信息**。纯中文界面，SwiftUI 现代卡片设计，适配深色模式与 iPad，全屏显示（无黑边）。

- **发布仓库**：公开仓库 [`yoyo520956/iOS-Explorer`](https://github.com/yoyo520956/iOS-Explorer)
- **应用名称**：iOS 探索者
- **包标识（Bundle ID）**：`com.yoyo520956.iosexplorer`
- **系统要求**：iOS 17.0 及以上
- **技术栈**：Swift 5 / SwiftUI / CoreMotion / CoreTelephony / CoreBluetooth / CoreNFC / NearbyInteraction / LocalAuthentication / AVFoundation（仅用于读取镜头硬件参数），全部使用苹果公开 API，无私有 API、无越狱、无漏洞利用。
- **隐私**：不联网、不收集、不上传任何信息，所有数据只在本机读取并显示。

## 版本说明

### v1.1.0（当前）
- **按用户反馈精简范围**：应用只保留「查看硬件信息」单一功能，移除了相机拍照与文件管理（原「文件」「相机」标签页及相关代码、权限文案全部删除）。
- **修复无图标**：补上真实 App 图标（1024×1024 蓝紫渐变 + 芯片图形，单尺寸 universal 写法）。
- **修复全屏黑边**：加入 `UILaunchScreen` 启动屏配置，iPhone SE（第 3 代）等机型按原生分辨率全屏显示，不再有大黑边。
- **硬件信息大幅扩充**：新增机型营销名/芯片/屏幕尺寸/PPI 映射表（覆盖 iPhone 12～17 系列与 SE 第 3 代）、L1/L2 缓存、可用内存、重要可用容量、IPv4/IPv6 与子网掩码、网络制式（5G/LTE）、气压计、计步器、LiDAR、UWB、NFC、开机时间等。

### v1.0.x（已作废）
- v1.0.0 / v1.0.1 为三合一版本（相机 + 文件管理 + 硬件信息）；其中 v1.0.0 的 IPA 缺 `CFBundleExecutable` 无法安装。请使用 v1.1.0。

## 功能一览（底部三个中文标签页）

### 1. 概览
渐变设备头卡（机型营销名、设备名、机型标识、系统版本）、存储环形进度图、内存 / 电池 / 处理器 / 屏幕刷新率四张信息卡。

### 2. 硬件（硬件信息中心）
分组列表展示，**点任意一行即可复制**，也可一键复制全部，共 11 个分组、约 70 项：

- **设备**：机型营销名（如 iPhone SE（第 3 代））、机型标识符（如 iPhone14,6）、设备名称、设备类型、系统名称与版本、IDFV、机身销售型号（A 编号，系统未开放）
- **屏幕**：像素分辨率、逻辑分辨率（pt）、缩放系数、对角线尺寸（英寸）、PPI、当前亮度、最大刷新率（120Hz 标注 ProMotion）、P3 广色域、原彩显示（系统未开放）
- **处理器**：芯片名（A14～A19 Pro 按机型映射）、CPU 核心数、活跃核心数、arm64 架构、机器字长、L1 / L2 / L3 缓存（sysctl 可得时显示）
- **内存**：总物理内存、当前可用内存、本应用已用内存、应用可用内存上限、内存页大小
- **存储空间**：总容量、可用容量、重要可用容量、已用容量
- **电池**：电量、充电状态、低电量模式、热状态；电池健康度 / 循环次数 / 温度（系统未开放，已标注）
- **网络**：各接口 IPv4 / IPv6 地址（Wi-Fi、蜂窝）、子网掩码、运营商、网络制式（5G NR / LTE 等）、移动国家码 / 网络码、VoIP 支持、主机名
- **传感器与生物识别**：Face ID / Touch ID、加速度计、陀螺仪、磁力计、气压计、设备运动、计步器、LiDAR、UWB、距离 / 环境光传感器（系统未开放，已标注）
- **相机硬件**（仅参数展示，无拍照功能）：镜头数量与类型、逐镜头最大分辨率、闪光灯有无、4K 支持
- **系统与辅助功能**：开机时间、已运行时长、时区、语言与地区、日历、VoiceOver、减弱动态效果、降低透明度、粗体文字、智能反转、深色模式
- **其他能力**：蓝牙授权状态、蓝牙电源状态（未开放免授权同步查询）、NFC（NDEF）、多点触控

### 3. 设置（设置与关于）
应用介绍与版本、本机机型、数据与隐私说明、系统未开放数据说明、打开系统设置入口。

## 系统未开放的数据（重要说明）

以下数据苹果未向普通应用开放，本应用在对应行明确标注「系统未开放」，不存在绕过手段：

- 真实 UDID、机身销售型号（A 编号）
- 电池健康度、电池循环次数、电池温度
- 原彩显示开关状态
- 距离 / 环境光传感器原始读数
- iOS 16 起运营商信息受限，可能为空

## 云端构建未签名 IPA（GitHub Actions）

仓库内置工作流 `.github/workflows/build-ipa.yml`：

- 触发方式：手动 `workflow_dispatch`，或 push / PR 到 `main` 分支
- 运行环境：`macos-15`（GitHub 托管的 macOS 运行器，自带 Xcode）
- 步骤：`xcodebuild build`（Release、iphoneos SDK、`CODE_SIGNING_ALLOWED=NO` 无签名构建）→ 将 `.app` 放入 `Payload/` 打包为标准未签名 IPA → 上传构建产物 / 附加到 Releases。

### 本地构建（可选，需 Mac）

```bash
git clone https://github.com/yoyo520956/iOS-Explorer.git
cd iOS-Explorer
open iOSExplorer.xcodeproj   # 用 Xcode 15+ 打开
```

工程双保险：仓库同时提供 `project.yml`（XcodeGen 配置）与已生成的 `iOSExplorer.xcodeproj`，CI 直接使用后者。

## 安装说明（未签名 IPA）

⚠️ **未签名 IPA 不能直接安装**，请任选一种自签方式：

- **全能签 / AltStore / SideStore**：导入标准 IPA 后用你的 Apple ID / 证书签名安装；
- **TrollStore（巨魔）**：仅支持特定 iOS 版本的设备；
- **自有开发者证书**：用 Apple 开发者账号证书重新签名后安装。

## 目录结构

```
iOS-Camera-Explorer/
├── README.md
├── project.yml                        # XcodeGen 配置（双保险）
├── generate-project.sh                # 可选：重新生成工程脚本
├── .github/workflows/build-ipa.yml    # 云端构建未签名 IPA
├── iOSExplorer.xcodeproj/             # 已生成的 Xcode 工程（含共享 Scheme）
└── iOSExplorer/
    ├── iOSExplorerApp.swift           # 应用入口
    ├── ContentView.swift              # 三个中文标签页（概览 / 硬件 / 设置）
    ├── Info.plist                     # 中文应用名、UILaunchScreen 全屏配置
    ├── Assets.xcassets/               # 图标（1024×1024）与主题色
    ├── Models/DeviceInfoItem.swift    # 硬件信息数据模型
    ├── Services/DeviceInfoService.swift  # 全部硬件信息采集与机型映射表
    ├── Utilities/Formatters.swift     # 容量格式化
    └── Views/
        ├── Home/HomeView.swift
        ├── Hardware/HardwareInfoView.swift
        └── Settings/SettingsView.swift
```

## 验证状态说明

本项目在 Linux 环境下完成开发与静态检查：plist 语法解析、App 图标尺寸/色彩模式验证、工程文件（project.pbxproj）用 OpenStep plist 解析器完整解析（无双逗号、无未定义引用、rootObject 存在）、Swift 括号平衡粗检与已删除文件的残留引用检查。**受环境限制，未做 Xcode 真机 / 模拟器编译验证**；实际构建以 GitHub Actions（macos-15）的结果为准。
