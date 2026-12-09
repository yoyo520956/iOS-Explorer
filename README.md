# iOS 探索者

> 相机 + 仿 Windows 资源管理器的文件管理 + 硬件信息中心，三合一的 iOS 工具应用。纯中文界面，SwiftUI 现代卡片设计，适配深色模式与 iPad。

- **发布仓库**：公开仓库 [`yoyo520956/iOS-Explorer`](https://github.com/yoyo520956/iOS-Explorer)（新建仓库发布，不在 OpenMinis-Plus 发布）
- **应用名称**：iOS 探索者
- **包标识（Bundle ID）**：`com.yoyo520956.iosexplorer`
- **系统要求**：iOS 17.0 及以上
- **技术栈**：Swift 5 / SwiftUI / AVFoundation / PhotosUI / CoreMotion / CoreTelephony / LocalAuthentication，全部使用苹果公开 API，无私有 API、无越狱、无漏洞利用。

## 功能一览（底部五个中文标签页）

### 1. 首页（概览）
渐变设备头卡（设备名、机型标识、系统版本）、存储环形进度图、内存 / 电池 / 处理器 / 屏幕刷新率四张信息卡、使用小贴士。

### 2. 文件（仿 Windows 资源管理器）
- 面包屑路径导航（此应用 › 文件夹 › 子文件夹…）+ 返回上级
- 文件 / 文件夹列表：图标、大小、修改时间，文件夹优先
- 新建文件夹、新建文本文件、重命名、删除（滑动操作 + 确认）、移动到指定文件夹
- 按名称 / 大小 / 修改时间排序，搜索当前文件夹
- 通过系统文件选择器（DocumentPicker）导入外部文件；通过系统分享导出文件
- 底部实时显示沙盒占用与设备可用空间；所有读写都在应用沙盒 `Documents` 内真实进行

### 3. 相机
- AVFoundation 实时预览，前后摄像头切换
- 闪光灯三档（关闭 / 自动 / 开启）、九宫格网格线开关
- 拍照后同时保存到：应用内「相机照片」文件夹（文件页可见）+ 系统相册
- 左下角最近照片缩略图，一键进入应用内相册网格浏览，可从系统相册选图导入、分享导出
- 无权限时显示中文说明页并提供前往系统设置的入口；模拟器无相机硬件会给出提示

### 4. 硬件（硬件信息中心）
分组列表展示，**点任意一行即可复制**，也可一键复制全部：
- **设备**：设备名、机型标识符（如 iPhone16,2）、型号、系统名与版本、语言、时区、IDFV
- **屏幕**：逻辑 / 物理分辨率、缩放因子、亮度、最大刷新率（120Hz 标注 ProMotion）、P3 广色域
- **处理器与内存**：核心数、活跃核心数、arm64 架构、总物理内存、本应用占用内存、系统运行时间
- **存储**：总容量 / 可用 / 已用
- **电池**：电量、充电状态、低电量模式、设备热状态
- **网络**：各网卡 IP 地址（`getifaddrs`，en0 为 Wi-Fi）、运营商（CoreTelephony）、主机名
- **传感器与生物识别**：Face ID / Touch ID 可用性（LocalAuthentication）、陀螺仪 / 加速度计 / 磁力计 / 设备运动（CoreMotion）
- **相机硬件**：逐个列出广角 / 长焦 / 超广角 / 原深感等镜头及其最大分辨率
- **其他能力**：蓝牙说明、多点触控、减弱动态效果、粗体文字、深色模式

### 5. 设置（设置与关于）
相机 / 相册 / 麦克风权限状态一览、一键跳转系统设置、沙盒占用统计、关于信息与沙盒限制说明。

## iOS 沙盒限制（重要说明）

受 iOS 沙盒机制限制，任何普通应用（包括本应用）都只能访问：

1. **自己的沙盒文件夹**（本应用的 Documents 等目录）；
2. **经你授权的照片库内容**；
3. **通过系统文件选择器由你手动选定的文件**。

无法、也不会尝试访问其他应用的私有数据、系统根目录或系统文件。以下数据系统未向普通应用开放，本应用在对应行明确标注「系统未开放」，不存在绕过手段：

- 真实 UDID（只能获得会变化的供应商标识 IDFV）
- 电池温度、电池健康度
- 原彩显示开关状态
- iOS 16 起运营商信息受限，可能为空

## 云端构建未签名 IPA（GitHub Actions）

仓库内置工作流 `.github/workflows/build-ipa.yml`：

- 触发方式：手动 `workflow_dispatch`，或 push / PR 到 `main` 分支
- 运行环境：`macos-14`（GitHub 托管的 macOS 运行器，自带 Xcode）
- 步骤：`xcodebuild build`（Release、iphoneos SDK、`CODE_SIGNING_ALLOWED=NO` 无签名构建）→ 将 `.app` 放入 `Payload/` 打包为 `iOS-Explorer-unsigned.ipa` → 通过 `actions/upload-artifact` 上传构建产物（保留 30 天），正式发布时可把 IPA 附加到 GitHub Releases 供下载。

### 本地构建（可选，需 Mac）

```bash
git clone https://github.com/yoyo520956/iOS-Explorer.git
cd iOS-Explorer
open iOSExplorer.xcodeproj   # 用 Xcode 15+ 打开，真机运行时在 Signing 中选择你的团队
```

工程双保险：仓库同时提供 `project.yml`（XcodeGen 配置）与已生成的 `iOSExplorer.xcodeproj`，CI 直接使用后者，不依赖额外工具。装有 XcodeGen 时可运行 `./generate-project.sh` 重新生成工程。

## 安装说明（未签名 IPA）

⚠️ **未签名 IPA 不能直接安装**，这是苹果的签名机制决定的。请任选一种自签方式：

- **AltStore / SideStore**：用你的 Apple ID 自签安装（免费账号签名有效期 7 天，需定期刷新）；
- **TrollStore（巨魔）**：仅支持特定 iOS 版本的设备，可实现近乎永久签名；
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
    ├── ContentView.swift              # 五个中文标签页
    ├── Info.plist                     # 中文应用名与中文权限文案
    ├── Assets.xcassets/               # 图标与主题色
    ├── Models/                        # FileItem、DeviceInfoItem 等模型
    ├── Services/                      # DeviceInfoService / FileService / CameraService
    ├── Utilities/Formatters.swift     # 容量、日期格式化
    └── Views/
        ├── Home/HomeView.swift
        ├── Files/FileManagerView.swift
        ├── Camera/CameraView.swift / PhotoGalleryView.swift
        ├── Hardware/HardwareInfoView.swift
        └── Settings/SettingsView.swift
```

## 验证状态说明

本项目在 Linux 环境下完成开发与静态检查（plist 语法、工程文件结构、文件引用完整性、Swift 括号平衡粗检）。**受环境限制，未做 Xcode 真机 / 模拟器编译验证**；首次云端构建请以 GitHub Actions（macos-14）的实际结果为准，如有编译错误按日志修复即可。
