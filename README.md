<div align="center">
  <img src="assets/icon.png" alt="FrameSnap icon" width="128">
  <h1>FrameSnap</h1>
  <p>
    A lightweight, native macOS app for scrubbing local videos frame by frame
    and saving exact moments in full resolution.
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
  <p><strong>English</strong> | <a href="./README.zh-CN.md">简体中文</a></p>
</div>

## Features

- **Pure Native & Lightweight** — Built with SwiftUI, AVFoundation, and ImageIO with zero third-party dependencies (~2 MB Universal `.app` bundle).
- **Frame-Accurate Scrubbing** — Retina filmstrip timeline with zero-tolerance seeking, hover timestamp preview, and single-frame stepping based on the video's native frame rate.
- **Instant Save & Copy** — One keypress (`S` or `⌘S`) extracts and saves the exact full-resolution frame without interrupting dialogs, or press `⌘C` to copy directly to the clipboard.
- **Native macOS Design** — Unified toolbar, native right-side inspector for saved frames, standard Settings window (`⌘,`), and full Light / Dark Mode support.

## Installation

### Download from Releases (Recommended)

1. Download the latest `FrameSnap-v*.dmg` (Universal: Apple Silicon & Intel) from [GitHub Releases](https://github.com/HashCookie/FrameSnap/releases/latest).
2. Open the `.dmg` and drag **FrameSnap.app** into **Applications**.
3. Since this open-source app is ad-hoc signed without paid Apple notarization, run once if macOS Gatekeeper blocks the first launch:

```sh
xattr -cr /Applications/FrameSnap.app
```

### Build from Source

Requires macOS 14.0+ and Xcode 16+ (Swift 6.0+).

```sh
git clone https://github.com/HashCookie/FrameSnap.git
cd FrameSnap
./scripts/build_app.sh
open dist/FrameSnap.app
```

Drag and drop any local video (`MP4`, `MOV`, `M4V`) into the window—or press `⌘O`—to start picking frames.

## Keyboard Shortcuts

| Action                     | Shortcut                  |
| -------------------------- | ------------------------- |
| Open local video           | `⌘O`                      |
| Play / Pause               | `Space`                   |
| Previous / Next frame      | `←` / `→`                 |
| Jump backward / forward 1s | `Shift + ←` / `Shift + →` |
| Save current frame         | `S` or `⌘S`               |
| Copy current frame         | `⌘C`                      |
| Open Settings              | `⌘,`                      |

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

# Build Universal Binary + .dmg / .zip / SHA256SUMS.txt
./scripts/build_app.sh --version 1.0.0 --universal --package
```

## License

[MIT](./LICENSE)
