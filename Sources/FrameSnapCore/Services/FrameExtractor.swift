@preconcurrency import AVFoundation
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

public struct VideoMetadata: Sendable, Equatable {
    public let durationSeconds: Double
    public let nominalFrameRate: Double
    public let naturalSize: CGSize

    public var frameDurationSeconds: Double {
        nominalFrameRate > 0 ? (1.0 / nominalFrameRate) : (1.0 / 30.0)
    }

    public var resolutionText: String {
        "\(Int(naturalSize.width.rounded())) × \(Int(naturalSize.height.rounded()))"
    }

    public var fpsText: String {
        if abs(nominalFrameRate.rounded() - nominalFrameRate) < 0.05 {
            return "\(Int(nominalFrameRate.rounded())) fps"
        }
        return String(format: "%.2f fps", nominalFrameRate)
    }
}

public enum FrameExtractionError: LocalizedError {
    case missingVideoTrack
    case invalidDuration
    case failedToCreateDestination(URL)
    case failedToFinalizeImage(URL)

    public var errorDescription: String? {
        switch self {
        case .missingVideoTrack:
            return "该文件不包含有效的视频轨道"
        case .invalidDuration:
            return "无法读取视频时长"
        case .failedToCreateDestination(let url):
            return "无法创建图片文件：\(url.lastPathComponent)"
        case .failedToFinalizeImage(let url):
            return "图片编码写入失败：\(url.lastPathComponent)"
        }
    }
}

public enum FrameExtractor {
    public static func loadMetadata(for url: URL) async throws -> VideoMetadata {
        let asset = AVURLAsset(url: url)
        return try await loadMetadata(for: asset)
    }

    public static func loadMetadata(for asset: AVAsset) async throws -> VideoMetadata {
        let duration = try await asset.load(.duration)
        let durationSeconds = duration.seconds
        guard durationSeconds.isFinite, durationSeconds > 0 else {
            throw FrameExtractionError.invalidDuration
        }

        let videoTracks = try await asset.loadTracks(withMediaType: .video)
        guard let track = videoTracks.first else {
            throw FrameExtractionError.missingVideoTrack
        }

        let rawFPS = try await track.load(.nominalFrameRate)
        let fps = rawFPS > 0 ? Double(rawFPS) : 30.0

        let rawSize = try await track.load(.naturalSize)
        let transform = try await track.load(.preferredTransform)
        let transformedRect = CGRect(origin: .zero, size: rawSize).applying(transform)
        let naturalSize = CGSize(width: abs(transformedRect.width), height: abs(transformedRect.height))

        return VideoMetadata(
            durationSeconds: durationSeconds,
            nominalFrameRate: fps,
            naturalSize: naturalSize
        )
    }

    public static func extractFrame(from asset: AVAsset, at time: CMTime) async throws -> CGImage {
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = .zero

        let (cgImage, _) = try await generator.image(at: time)
        return cgImage
    }

    public static func generateTimelineThumbnails(
        from asset: AVAsset,
        durationSeconds: Double,
        count: Int = 12,
        maxPixelWidth: CGFloat = 320
    ) async -> [CGImage] {
        guard count > 0, durationSeconds > 0 else { return [] }

        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        // 高度设为 0 表示按宽度等比缩放，避免竖屏视频宽度被过度压缩导致 Retina 屏发糊
        generator.maximumSize = CGSize(width: maxPixelWidth, height: 0)
        let tolerance = CMTime(seconds: min(0.3, durationSeconds / Double(count * 2)), preferredTimescale: 600)
        generator.requestedTimeToleranceBefore = tolerance
        generator.requestedTimeToleranceAfter = tolerance

        var thumbnails: [CGImage] = []
        thumbnails.reserveCapacity(count)

        for index in 0..<count {
            if Task.isCancelled { break }
            let progress = count == 1 ? 0.5 : Double(index) / Double(count - 1)
            let seconds = min(max(progress * durationSeconds, 0), max(0, durationSeconds - 0.02))
            let time = CMTime(seconds: seconds, preferredTimescale: 600)
            if let (image, _) = try? await generator.image(at: time) {
                thumbnails.append(image)
            }
        }
        return thumbnails
    }

    public static func saveFrame(
        _ cgImage: CGImage,
        videoURL: URL,
        atSeconds seconds: Double,
        config: ExportConfiguration,
        fileManager: FileManager = .default
    ) throws -> URL {
        try fileManager.createDirectory(
            at: config.outputDirectory,
            withIntermediateDirectories: true
        )

        let baseName = videoURL.deletingPathExtension().lastPathComponent
        let destinationURL = makeUniqueFileURL(
            directory: config.outputDirectory,
            baseName: baseName,
            timestampSeconds: seconds,
            format: config.format,
            fileManager: fileManager
        )

        guard let destination = CGImageDestinationCreateWithURL(
            destinationURL as CFURL,
            config.format.utType.identifier as CFString,
            1,
            nil
        ) else {
            throw FrameExtractionError.failedToCreateDestination(destinationURL)
        }

        var options: [CFString: Any] = [:]
        if config.format == .jpg {
            options[kCGImageDestinationLossyCompressionQuality] = config.jpegQuality
        }

        CGImageDestinationAddImage(destination, cgImage, options as CFDictionary)

        guard CGImageDestinationFinalize(destination) else {
            throw FrameExtractionError.failedToFinalizeImage(destinationURL)
        }

        return destinationURL
    }

    public static func makeUniqueFileURL(
        directory: URL,
        baseName: String,
        timestampSeconds: Double,
        format: ImageFormat,
        fileManager: FileManager = .default
    ) -> URL {
        let sanitizedBase = sanitizeFilename(baseName)
        let timePart = formatTimestamp(timestampSeconds, forFilename: true)
        let stem = "\(sanitizedBase)_\(timePart)"

        var candidate = directory.appendingPathComponent("\(stem).\(format.fileExtension)")
        var suffix = 2
        while fileManager.fileExists(atPath: candidate.path) {
            candidate = directory.appendingPathComponent("\(stem)_\(suffix).\(format.fileExtension)")
            suffix += 1
        }
        return candidate
    }

    public static func formatTimestamp(_ seconds: Double, forFilename: Bool = false) -> String {
        let clamped = max(0, seconds.isFinite ? seconds : 0)
        let totalMilliseconds = Int((clamped * 1000).rounded())
        let ms = totalMilliseconds % 1000
        let totalSeconds = totalMilliseconds / 1000
        let secs = totalSeconds % 60
        let mins = (totalSeconds / 60) % 60
        let hours = totalSeconds / 3600

        if forFilename {
            if hours > 0 {
                return String(format: "%02d-%02d-%02d-%03d", hours, mins, secs, ms)
            }
            return String(format: "%02d-%02d-%03d", mins, secs, ms)
        } else {
            if hours > 0 {
                return String(format: "%02d:%02d:%02d.%03d", hours, mins, secs, ms)
            }
            return String(format: "%02d:%02d.%03d", mins, secs, ms)
        }
    }

    public static func makeThumbnail(from cgImage: CGImage, maxPixelDimension: CGFloat = 180) -> CGImage {
        let width = CGFloat(cgImage.width)
        let height = CGFloat(cgImage.height)
        guard width > 0, height > 0 else { return cgImage }

        let scale = min(maxPixelDimension / max(width, height), 1.0)
        guard scale < 1.0 else { return cgImage }

        let targetWidth = max(1, Int((width * scale).rounded()))
        let targetHeight = max(1, Int((height * scale).rounded()))

        guard let context = CGContext(
            data: nil,
            width: targetWidth,
            height: targetHeight,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: cgImage.colorSpace ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return cgImage
        }

        context.interpolationQuality = .high
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: targetWidth, height: targetHeight))
        return context.makeImage() ?? cgImage
    }

    private static func sanitizeFilename(_ name: String) -> String {
        let forbidden = CharacterSet(charactersIn: "/:\\?%*|\"<>")
        let cleaned = name.components(separatedBy: forbidden).joined(separator: "_")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? "frame" : cleaned
    }
}
