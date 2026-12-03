#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="FrameSnap"
BUNDLE_ID="com.framesnap.app"
DIST_DIR="$ROOT_DIR/dist"
APP_BUNDLE="$DIST_DIR/$APP_NAME.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

VERSION="${VERSION:-1.0.0}"
UNIVERSAL=false
PACKAGE_RELEASE=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        --version)
            VERSION="${2#v}"
            shift 2
            ;;
        --universal)
            UNIVERSAL=true
            shift
            ;;
        --package)
            PACKAGE_RELEASE=true
            shift
            ;;
        *)
            echo "未知参数: $1"
            echo "用法: $0 [--version 1.0.0] [--universal] [--package]"
            exit 1
            ;;
    esac
done

BUILD_FLAGS=(-c release --disable-sandbox)
if [[ "$UNIVERSAL" == true ]]; then
    BUILD_FLAGS+=(--arch arm64 --arch x86_64)
fi

echo "==> 编译 Release 版本 (version=$VERSION, universal=$UNIVERSAL)..."
cd "$ROOT_DIR"
swift build "${BUILD_FLAGS[@]}"

BIN_PATH="$(swift build "${BUILD_FLAGS[@]}" --show-bin-path)/$APP_NAME"
if [[ ! -f "$BIN_PATH" ]]; then
    echo "错误：未找到编译产物 $BIN_PATH"
    exit 1
fi

echo "==> 组装 $APP_NAME.app..."
rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"
cp "$BIN_PATH" "$MACOS_DIR/$APP_NAME"
chmod +x "$MACOS_DIR/$APP_NAME"

# 生成原生矢量应用图标（直接输出标准 AppIcon.icns，无外部工具依赖）
swift - "$RESOURCES_DIR/AppIcon.icns" <<'SWIFT'
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let outICNS = CommandLine.arguments[1]
let entries: [(Int, String)] = [
    (128, "ic07"),
    (256, "ic08"),
    (512, "ic09"),
    (1024, "ic10")
]

let colorSpace = CGColorSpaceCreateDeviceRGB()
var chunks = Data()

for (px, ostype) in entries {
    guard let ctx = CGContext(
        data: nil,
        width: px,
        height: px,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { continue }

    let size = CGFloat(px)
    let inset = size * 0.08
    let rect = CGRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
    let radius = size * 0.22

    let bgPath = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    ctx.saveGState()
    ctx.addPath(bgPath)
    ctx.clip()
    let colors = [
        CGColor(colorSpace: colorSpace, components: [0.09, 0.14, 0.26, 1.0])!,
        CGColor(colorSpace: colorSpace, components: [0.16, 0.46, 0.94, 1.0])!
    ] as CFArray
    if let gradient = CGGradient(colorsSpace: colorSpace, colors: colors, locations: [0.0, 1.0]) {
        ctx.drawLinearGradient(
            gradient,
            start: CGPoint(x: rect.minX, y: rect.minY),
            end: CGPoint(x: rect.maxX, y: rect.maxY),
            options: []
        )
    }
    ctx.restoreGState()

    let frameInsetX = size * 0.22
    let frameInsetY = size * 0.28
    let frameRect = CGRect(
        x: frameInsetX,
        y: frameInsetY,
        width: size - frameInsetX * 2,
        height: size - frameInsetY * 2
    )
    let framePath = CGPath(
        roundedRect: frameRect,
        cornerWidth: size * 0.06,
        cornerHeight: size * 0.06,
        transform: nil
    )
    ctx.setStrokeColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.95)
    ctx.setLineWidth(max(1.5, size * 0.045))
    ctx.addPath(framePath)
    ctx.strokePath()

    let dotSize = size * 0.17
    let dotRect = CGRect(
        x: (size - dotSize) / 2,
        y: (size - dotSize) / 2,
        width: dotSize,
        height: dotSize
    )
    ctx.setFillColor(red: 1.0, green: 0.36, blue: 0.36, alpha: 1.0)
    ctx.fillEllipse(in: dotRect)

    guard let cgImage = ctx.makeImage() else { continue }
    let pngData = NSMutableData()
    guard let dest = CGImageDestinationCreateWithData(pngData, UTType.png.identifier as CFString, 1, nil) else { continue }
    CGImageDestinationAddImage(dest, cgImage, nil)
    guard CGImageDestinationFinalize(dest) else { continue }

    let data = pngData as Data
    chunks.append(ostype.data(using: .ascii)!)
    var chunkLength = UInt32(8 + data.count).bigEndian
    chunks.append(Data(bytes: &chunkLength, count: 4))
    chunks.append(data)
}

var icns = Data()
icns.append("icns".data(using: .ascii)!)
var totalLength = UInt32(8 + chunks.count).bigEndian
icns.append(Data(bytes: &totalLength, count: 4))
icns.append(chunks)

try icns.write(to: URL(fileURLWithPath: outICNS))
SWIFT

cat > "$CONTENTS_DIR/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>zh_CN</string>
    <key>CFBundleDisplayName</key>
    <string>FrameSnap</string>
    <key>CFBundleExecutable</key>
    <string>FrameSnap</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>FrameSnap</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>${VERSION}</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
    <key>CFBundleDocumentTypes</key>
    <array>
        <dict>
            <key>CFBundleTypeName</key>
            <string>Video</string>
            <key>CFBundleTypeRole</key>
            <string>Viewer</string>
            <key>LSItemContentTypes</key>
            <array>
                <string>public.movie</string>
                <string>public.mpeg-4</string>
                <string>com.apple.quicktime-movie</string>
            </array>
        </dict>
    </array>
</dict>
</plist>
PLIST

echo "==> 进行本地 Ad-Hoc 签名..."
codesign --force --deep --sign - "$APP_BUNDLE"

if [[ "$PACKAGE_RELEASE" == true ]]; then
    echo "==> 生成 Release 分发包 (.dmg / .zip / SHA256SUMS.txt)..."
    DMG_PATH="$DIST_DIR/${APP_NAME}-v${VERSION}.dmg"
    ZIP_PATH="$DIST_DIR/${APP_NAME}-v${VERSION}.zip"
    STAGING_DIR="$DIST_DIR/dmg-staging"

    rm -rf "$STAGING_DIR" "$DMG_PATH" "$ZIP_PATH" "$DIST_DIR/SHA256SUMS.txt"
    mkdir -p "$STAGING_DIR"
    cp -R "$APP_BUNDLE" "$STAGING_DIR/"
    ln -s /Applications "$STAGING_DIR/Applications"

    hdiutil create \
        -volname "$APP_NAME" \
        -srcfolder "$STAGING_DIR" \
        -ov \
        -format UDZO \
        "$DMG_PATH" >/dev/null
    rm -rf "$STAGING_DIR"

    ditto -c -k --sequesterRsrc --keepParent "$APP_BUNDLE" "$ZIP_PATH"

    (
        cd "$DIST_DIR"
        shasum -a 256 "$(basename "$DMG_PATH")" "$(basename "$ZIP_PATH")" > SHA256SUMS.txt
    )

    echo "==> Release 产物已生成："
    echo "    $DMG_PATH"
    echo "    $ZIP_PATH"
    echo "    $DIST_DIR/SHA256SUMS.txt"
else
    echo "==> 打包完成：$APP_BUNDLE"
fi
