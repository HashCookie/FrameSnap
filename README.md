<div align="center">
  <img src="assets/icon.png" alt="FrameSnap icon" width="128">
  <h1>FrameSnap</h1>
  <p>
    A lightweight, native macOS app for scrubbing local videos frame by frame
    and saving exact moments in full resolution.
  </p>
  <p>
    <img
      src="https://img.shields.io/badge/macOS-14.0%2B-000000?logo=apple&logoColor=white"
      alt="macOS 14.0+"
    >
    <img
      src="https://img.shields.io/badge/Swift-6.0-F05138?logo=swift&logoColor=white"
      alt="Swift 6.0"
    >
    <img
      src="https://img.shields.io/badge/dependencies-0-brightgreen"
      alt="Zero dependencies"
    >
    <a href="./LICENSE"
      ><img
        src="https://img.shields.io/badge/license-MIT-blue"
        alt="MIT License"
      ></a
    >
  </p>
  <p><strong>English</strong> | <a href="./README.zh-CN.md">简体中文</a></p>
</div>

## Features

- **Pure Native & Lightweight** — Built with SwiftUI, AVFoundation, and ImageIO with zero third-party dependencies (~2 MB `.app` bundle).
- **Frame-Accurate Scrubbing** — Retina filmstrip timeline with zero-tolerance seeking, hover timestamp preview, and single-frame stepping based on the video's native frame rate.
- **Instant Save & Copy** — One keypress (`S` or `⌘S`) extracts and saves the exact full-resolution frame without interrupting dialogs, or press `⌘C` to copy directly to the clipboard.
- **Native macOS Design** — Unified toolbar, native right-side inspector for saved frames, standard Settings window (`⌘,`), and full Light / Dark Mode support.

## Quick Start

Requires macOS 14.0+ and Xcode 16+ (Swift 6.0+) to build from source.

```sh
# 1. Clone the repository
git clone https://github.com/HashCookie/FrameSnap.git
cd FrameSnap

# 2. Build and package dist/FrameSnap.app
./scripts/build_app.sh

# 3. Launch the app (or drag dist/FrameSnap.app into /Applications)
open dist/FrameSnap.app
```

Drag and drop any local video (`MP4`, `MOV`, `M4V`) into the window—or press `⌘O`—to start picking frames.

## Keyboard Shortcuts

| Action                      | Shortcut                |
| --------------------------- | ----------------------- |
| Open local video            | `⌘O`                    |
| Play / Pause                | `Space`                 |
| Previous / Next frame       | `←` / `→`               |
| Jump backward / forward 1s  | `Shift + ←` / `Shift + →` |
| Save current frame          | `S` or `⌘S`             |
| Copy current frame          | `⌘C`                    |
| Open Settings               | `⌘,`                    |

## Export & Settings

Click the format button in the toolbar (or press `⌘,`) to configure export preferences:

- **Format** — Lossless `PNG` or `JPG` with adjustable quality (50%–100%, default 90%).
- **Output Directory** — Save to a custom folder (defaults to `~/Desktop/FrameSnap`) or alongside the source video.
- **Collision-Free Naming** — Files are named `{video}_{MM-SS-mmm}.{ext}` with automatic numeric suffixes when capturing the same timestamp twice.

## Development

```sh
# Run in debug mode
swift run

# Run unit and end-to-end extraction tests
swift test
```

## License

[MIT](./LICENSE)
