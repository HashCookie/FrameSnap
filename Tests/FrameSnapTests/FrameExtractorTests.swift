import AVFoundation
import Foundation
import ImageIO
import Testing
@testable import FrameSnapCore

@Suite("FrameExtractor 核心逻辑测试")
struct FrameExtractorTests {
    @Test("时间码格式化（界面与文件名）")
    func testTimestampFormatting() {
        #expect(FrameExtractor.formatTimestamp(0) == "00:00.000")
        #expect(FrameExtractor.formatTimestamp(65.234) == "01:05.234")
        #expect(FrameExtractor.formatTimestamp(3661.5) == "01:01:01.500")
        #expect(FrameExtractor.formatTimestamp(65.234, forFilename: true) == "01-05-234")
        #expect(FrameExtractor.formatTimestamp(3661.5, forFilename: true) == "01-01-01-500")
        #expect(FrameExtractor.formatTimestamp(-5) == "00:00.000")
    }

    @Test("防重名文件名与非法字符清洗")
    func testUniqueFileNaming() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FrameSnapTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let first = FrameExtractor.makeUniqueFileURL(
            directory: tempDir,
            baseName: "my:video/clip",
            timestampSeconds: 12.5,
            format: .png
        )
        #expect(first.lastPathComponent == "my_video_clip_00-12-500.png")

        try Data("x".utf8).write(to: first)

        let second = FrameExtractor.makeUniqueFileURL(
            directory: tempDir,
            baseName: "my:video/clip",
            timestampSeconds: 12.5,
            format: .png
        )
        #expect(second.lastPathComponent == "my_video_clip_00-12-500_2.png")
    }

    @Test("PNG 与 JPG 编码写入及原分辨率校验")
    func testSaveFrameEncoding() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FrameSnapEncoding-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let context = try #require(
            CGContext(
                data: nil,
                width: 320,
                height: 180,
                bitsPerComponent: 8,
                bytesPerRow: 0,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            )
        )
        context.setFillColor(red: 0.15, green: 0.45, blue: 0.85, alpha: 1.0)
        context.fill(CGRect(x: 0, y: 0, width: 320, height: 180))
        let image = try #require(context.makeImage())

        let fakeVideoURL = tempDir.appendingPathComponent("demo.mp4")
        let outDir = tempDir.appendingPathComponent("exports", isDirectory: true)

        let pngURL = try FrameExtractor.saveFrame(
            image,
            videoURL: fakeVideoURL,
            atSeconds: 3.25,
            config: ExportConfiguration(format: .png, jpegQuality: 0.9, outputDirectory: outDir)
        )
        let jpgURL = try FrameExtractor.saveFrame(
            image,
            videoURL: fakeVideoURL,
            atSeconds: 3.25,
            config: ExportConfiguration(format: .jpg, jpegQuality: 0.85, outputDirectory: outDir)
        )

        #expect(FileManager.default.fileExists(atPath: pngURL.path))
        #expect(FileManager.default.fileExists(atPath: jpgURL.path))

        let pngSource = try #require(CGImageSourceCreateWithURL(pngURL as CFURL, nil))
        let decodedPNG = try #require(CGImageSourceCreateImageAtIndex(pngSource, 0, nil))
        #expect(decodedPNG.width == 320 && decodedPNG.height == 180)

        let jpgSource = try #require(CGImageSourceCreateWithURL(jpgURL as CFURL, nil))
        let decodedJPG = try #require(CGImageSourceCreateImageAtIndex(jpgSource, 0, nil))
        #expect(decodedJPG.width == 320 && decodedJPG.height == 180)
    }

    @Test("真实视频元信息读取、精准截帧与 PNG/JPG 保存")
    func testEndToEndVideoFrameExtraction() async throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FrameSnapE2E-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let videoURL = tempDir.appendingPathComponent("sample.mp4")
        let ffmpegPath = "/opt/homebrew/bin/ffmpeg"
        guard FileManager.default.fileExists(atPath: ffmpegPath) else {
            return
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: ffmpegPath)
        process.arguments = [
            "-y",
            "-f", "lavfi",
            "-i", "testsrc=duration=1.5:size=640x360:rate=30",
            "-c:v", "libx264",
            "-pix_fmt", "yuv420p",
            videoURL.path
        ]
        process.standardOutput = Pipe()
        process.standardError = Pipe()
        try process.run()
        process.waitUntilExit()
        #expect(process.terminationStatus == 0)

        // 1. 验证元信息
        let asset = AVURLAsset(url: videoURL)
        let metadata = try await FrameExtractor.loadMetadata(for: asset)
        #expect(metadata.naturalSize == CGSize(width: 640, height: 360))
        #expect(abs(metadata.nominalFrameRate - 30.0) < 0.5)
        #expect(metadata.durationSeconds >= 1.4 && metadata.durationSeconds <= 1.6)

        // 2. 验证精准截帧与原分辨率
        let targetTime = CMTime(seconds: 0.75, preferredTimescale: 600)
        let cgImage = try await FrameExtractor.extractFrame(from: asset, at: targetTime)
        #expect(cgImage.width == 640)
        #expect(cgImage.height == 360)

        // 3. 验证 PNG 与 JPG 写入及可读性
        let outDir = tempDir.appendingPathComponent("out", isDirectory: true)
        let pngURL = try FrameExtractor.saveFrame(
            cgImage,
            videoURL: videoURL,
            atSeconds: 0.75,
            config: ExportConfiguration(format: .png, jpegQuality: 0.9, outputDirectory: outDir)
        )
        let jpgURL = try FrameExtractor.saveFrame(
            cgImage,
            videoURL: videoURL,
            atSeconds: 0.75,
            config: ExportConfiguration(format: .jpg, jpegQuality: 0.85, outputDirectory: outDir)
        )

        #expect(FileManager.default.fileExists(atPath: pngURL.path))
        #expect(FileManager.default.fileExists(atPath: jpgURL.path))

        let pngSource = try #require(CGImageSourceCreateWithURL(pngURL as CFURL, nil))
        let decodedPNG = try #require(CGImageSourceCreateImageAtIndex(pngSource, 0, nil))
        #expect(decodedPNG.width == 640 && decodedPNG.height == 360)

        let jpgSource = try #require(CGImageSourceCreateWithURL(jpgURL as CFURL, nil))
        let decodedJPG = try #require(CGImageSourceCreateImageAtIndex(jpgSource, 0, nil))
        #expect(decodedJPG.width == 640 && decodedJPG.height == 360)

        // 4. 验证胶片缩略图生成
        let thumbs = await FrameExtractor.generateTimelineThumbnails(
            from: asset,
            durationSeconds: metadata.durationSeconds,
            count: 6
        )
        #expect(thumbs.count == 6)
    }
}
