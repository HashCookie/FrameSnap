import CoreGraphics
import Foundation
import Observation
import UniformTypeIdentifiers

public enum ImageFormat: String, CaseIterable, Identifiable, Sendable {
    case png
    case jpg

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .png: return "PNG"
        case .jpg: return "JPG"
        }
    }

    public var fileExtension: String {
        switch self {
        case .png: return "png"
        case .jpg: return "jpg"
        }
    }

    public var utType: UTType {
        switch self {
        case .png: return .png
        case .jpg: return .jpeg
        }
    }
}

public enum OutputDirectoryMode: String, CaseIterable, Identifiable, Sendable {
    case custom
    case sameAsVideo

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .custom: return "指定文件夹"
        case .sameAsVideo: return "视频同目录"
        }
    }
}

public struct ExportConfiguration: Sendable, Equatable {
    public let format: ImageFormat
    public let jpegQuality: Double
    public let outputDirectory: URL

    public init(format: ImageFormat, jpegQuality: Double, outputDirectory: URL) {
        self.format = format
        self.jpegQuality = min(max(jpegQuality, 0.1), 1.0)
        self.outputDirectory = outputDirectory
    }
}

public struct SavedFrameRecord: Identifiable, Sendable {
    public let id: UUID
    public let fileURL: URL
    public let timestampSeconds: Double
    public let formattedTimestamp: String
    public let savedAt: Date
    public let thumbnail: CGImage

    public init(
        id: UUID = UUID(),
        fileURL: URL,
        timestampSeconds: Double,
        formattedTimestamp: String,
        savedAt: Date = Date(),
        thumbnail: CGImage
    ) {
        self.id = id
        self.fileURL = fileURL
        self.timestampSeconds = timestampSeconds
        self.formattedTimestamp = formattedTimestamp
        self.savedAt = savedAt
        self.thumbnail = thumbnail
    }
}

@MainActor
@Observable
public final class ExportSettingsStore {
    private enum Keys {
        static let format = "framesnap.export.format"
        static let jpegQuality = "framesnap.export.jpegQuality"
        static let directoryMode = "framesnap.export.directoryMode"
        static let customDirectoryPath = "framesnap.export.customDirectoryPath"
    }

    private let defaults: UserDefaults

    public var format: ImageFormat {
        didSet { defaults.set(format.rawValue, forKey: Keys.format) }
    }

    public var jpegQuality: Double {
        didSet { defaults.set(jpegQuality, forKey: Keys.jpegQuality) }
    }

    public var directoryMode: OutputDirectoryMode {
        didSet { defaults.set(directoryMode.rawValue, forKey: Keys.directoryMode) }
    }

    public var customDirectoryURL: URL {
        didSet { defaults.set(customDirectoryURL.path, forKey: Keys.customDirectoryPath) }
    }

    public static var defaultOutputDirectory: URL {
        let desktop = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Desktop")
        return desktop.appendingPathComponent("FrameSnap", isDirectory: true)
    }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        if let rawFormat = defaults.string(forKey: Keys.format),
           let savedFormat = ImageFormat(rawValue: rawFormat) {
            self.format = savedFormat
        } else {
            self.format = .png
        }

        let savedQuality = defaults.double(forKey: Keys.jpegQuality)
        self.jpegQuality = savedQuality > 0 ? min(max(savedQuality, 0.1), 1.0) : 0.9

        if let rawMode = defaults.string(forKey: Keys.directoryMode),
           let savedMode = OutputDirectoryMode(rawValue: rawMode) {
            self.directoryMode = savedMode
        } else {
            self.directoryMode = .custom
        }

        if let savedPath = defaults.string(forKey: Keys.customDirectoryPath), !savedPath.isEmpty {
            self.customDirectoryURL = URL(fileURLWithPath: savedPath, isDirectory: true)
        } else {
            self.customDirectoryURL = Self.defaultOutputDirectory
        }
    }

    public func resolvedOutputDirectory(for videoURL: URL?) -> URL {
        switch directoryMode {
        case .custom:
            return customDirectoryURL
        case .sameAsVideo:
            if let videoURL {
                return videoURL.deletingLastPathComponent()
            }
            return customDirectoryURL
        }
    }

    public func makeConfiguration(for videoURL: URL?) -> ExportConfiguration {
        ExportConfiguration(
            format: format,
            jpegQuality: jpegQuality,
            outputDirectory: resolvedOutputDirectory(for: videoURL)
        )
    }
}
