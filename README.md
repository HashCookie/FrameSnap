# FrameSnap

一款轻量、原生的 macOS 视频精准挑帧保存工具。基于 SwiftUI 与 AVFoundation 构建，零第三方依赖，拖入本地视频即可逐帧定位任意瞬间并一键保存原画质图片。

## 核心特性

- **原生零依赖**：纯 Swift 6 + SwiftUI + AVFoundation + ImageIO，Apple Silicon 原生硬件解码，应用体积约 2 MB。
- **精准逐帧定位**：胶片缩略图时间轴支持零容差拖拽定位与悬停预览，按视频真实帧率逐帧微调。
- **极速一键直存**：不弹窗打断节奏，原分辨率无损提取并保存为 PNG 或 JPG（支持调节画质），自动按时间码命名防重名覆盖。
- **原生 macOS 体验**：采用 Unified Toolbar、原生右侧 Inspector 检查器与标准偏好设置窗口（`⌘,`），完整自适应系统浅色 / 深色模式。

## 快捷键

| 操作 | 快捷键 |
| :--- | :--- |
| 打开本地视频 | `⌘O` |
| 播放 / 暂停 | `Space` |
| 上一帧 / 下一帧 | `←` / `→` |
| 快退 / 快进 1 秒 | `Shift + ←` / `Shift + →` |
| 瞬间保存当前帧 | `S` 或 `⌘S` |
| 复制当前帧到剪贴板 | `⌘C` |
| 打开偏好设置 | `⌘,` |

## 系统要求

- macOS 14.0+
- Xcode 16+ / Swift 6.0+（仅源码编译时需要）

## 构建与运行

```bash
# 直接运行开发版
swift run

# 运行单元测试
swift test

# 编译 Release 并打包为可双击运行的 dist/FrameSnap.app
./scripts/build_app.sh
open dist/FrameSnap.app
```

## 项目结构

```text
FrameSnap/
├── Package.swift
├── scripts/
│   └── build_app.sh                       # Release 编译、图标生成与 Ad-Hoc 签名打包脚本
├── Sources/
│   ├── FrameSnapCore/                     # 核心业务库（可独立测试）
│   │   ├── Models/ExportSettings.swift    # 导出格式、画质与保存目录持久化
│   │   └── Services/FrameExtractor.swift  # AVAssetImageGenerator 精确截帧与 ImageIO 编码
│   └── FrameSnap/                         # macOS 应用层
│       ├── FrameSnapApp.swift             # 应用入口、菜单命令与 Settings 场景
│       ├── ViewModels/VideoPlayerViewModel.swift
│       └── Views/
│           ├── ContentView.swift          # 主界面与 Unified Toolbar
│           ├── PlayerCanvasView.swift     # AVPlayerLayer 画布封装
│           ├── TimelineScrubber.swift     # 胶片缩略图时间轴与无边框媒体控制按钮
│           ├── SavedFramesInspectorView.swift # 右侧已保存检查器
│           └── SettingsView.swift         # 导出 Popover 与偏好设置窗口
└── Tests/
    └── FrameSnapTests/
        └── FrameExtractorTests.swift      # 时间码、命名防重、编码及端到端截帧测试
```

## License

MIT
