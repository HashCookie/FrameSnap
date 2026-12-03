<div align="center">
  <img src="assets/icon.png" alt="FrameSnap icon" width="128">
  <h1>FrameSnap</h1>
  <p>
    一款轻量、原生的 macOS 视频精准挑帧保存工具，支持逐帧定位任意瞬间并一键保存原画质图片。
  </p>
  <p>
    <a href="https://github.com/HashCookie/FrameSnap/releases/latest"
      ><img
        src="https://img.shields.io/github/v/release/HashCookie/FrameSnap"
        alt="GitHub Release"
      ></a
    >
    <img
      src="https://img.shields.io/badge/macOS-14.0%2B-000000?logo=apple&logoColor=white"
      alt="macOS 14.0+"
    >
    <img
      src="https://img.shields.io/badge/Swift-6.0-F05138?logo=swift&logoColor=white"
      alt="Swift 6.0"
    >
    <a href="./LICENSE"
      ><img
        src="https://img.shields.io/badge/license-MIT-blue"
        alt="MIT License"
      ></a
    >
  </p>
  <p><a href="./README.md">English</a> | <strong>简体中文</strong></p>
</div>

## 核心特性

- **原生轻量零依赖** — 基于 SwiftUI、AVFoundation 与 ImageIO 构建，无第三方依赖，通用二进制打包体积仅约 2 MB。
- **精准逐帧定位** — Retina 胶片缩略图时间轴支持零容差拖拽与悬停时间预览，按视频真实帧率逐帧微调。
- **极速一键直存** — 按 `S` 或 `⌘S` 无弹窗瞬间保存原分辨率画面，或按 `⌘C` 直接复制到剪贴板。
- **原生 macOS 体验** — 统一标题工具栏、右侧原生已保存检查器、标准偏好设置窗口（`⌘,`），完整自适应系统浅色 / 深色模式。

## 安装使用

### 从 Releases 直接下载（推荐）

1. 前往 [GitHub Releases](https://github.com/HashCookie/FrameSnap/releases/latest) 下载最新的 `FrameSnap-v*.dmg`（支持 Apple Silicon 与 Intel 通用架构）。
2. 双击打开 `.dmg`，将 **FrameSnap.app** 拖入 **Applications（应用程序）**。
3. 由于本开源项目采用本地 Ad-Hoc 签名（未经付费 Apple 公证），首次打开如遇系统安全拦截，执行一次以下命令即可：

```sh
xattr -cr /Applications/FrameSnap.app
```

### 从源码构建

需要 macOS 14.0+ 及 Xcode 16+（Swift 6.0+）。

```sh
git clone https://github.com/HashCookie/FrameSnap.git
cd FrameSnap
./scripts/build_app.sh
open dist/FrameSnap.app
```

将本地视频（`MP4`、`MOV`、`M4V`）直接拖入窗口，或按 `⌘O` 选择文件即可开始挑帧。

## 快捷键

| 操作               | 快捷键                    |
| ------------------ | ------------------------- |
| 打开本地视频       | `⌘O`                      |
| 播放 / 暂停        | `Space`                   |
| 上一帧 / 下一帧    | `←` / `→`                 |
| 快退 / 快进 1 秒   | `Shift + ←` / `Shift + →` |
| 瞬间保存当前帧     | `S` 或 `⌘S`               |
| 复制当前帧到剪贴板 | `⌘C`                      |
| 打开偏好设置       | `⌘,`                      |

## 导出与设置

点击工具栏右侧的格式按钮（或按 `⌘,`）即可调整导出选项：

- **图片格式** — 支持无损 `PNG` 或可调画质的 `JPG`（50%–100%，默认 90%）。
- **保存目录** — 支持自定义目录（默认 `~/Desktop/FrameSnap`）或直接保存到视频所在目录。
- **自动防重名** — 默认按 `{视频名}_{MM-SS-mmm}.{ext}` 命名，同一时间点重复截取自动递增后缀，绝不覆盖旧图。

## 开发与测试

```sh
# 运行开发版
swift run

# 运行单元测试与端到端截帧测试
swift test

# 编译通用二进制并生成 .dmg / .zip / SHA256SUMS.txt
./scripts/build_app.sh --version 1.0.0 --universal --package
```

## License

[MIT](./LICENSE)
