import AppKit
@preconcurrency import AVFoundation
import FrameSnapCore
import Observation
import SwiftUI
import UniformTypeIdentifiers

@MainActor
@Observable
final class VideoPlayerViewModel {
    let player = AVPlayer()
    var settings = ExportSettingsStore()

    var videoURL: URL?
    var metadata: VideoMetadata?
    var currentTimeSeconds: Double = 0
    var isPlaying: Bool = false
    var isLoading: Bool = false
    var isCapturing: Bool = false
    var shutterFlash: Bool = false

    var timelineThumbnails: [CGImage] = []
    var savedFrames: [SavedFrameRecord] = []

    var toastMessage: String?
    var lastSavedURL: URL?
    var errorMessage: String?

    private var currentAsset: AVURLAsset?
    private var timeObserverToken: Any?
    private var endObserver: NSObjectProtocol?
    private var thumbnailTask: Task<Void, Never>?
    private var toastTask: Task<Void, Never>?

    private var isSeeking = false
    private var pendingSeekTime: CMTime?

    var hasVideo: Bool { videoURL != nil && metadata != nil }
    var durationSeconds: Double { metadata?.durationSeconds ?? 0 }

    init() {
        setupTimeObserver()
    }

    private func setupTimeObserver() {
        let interval = CMTime(seconds: 1.0 / 30.0, preferredTimescale: 600)
        timeObserverToken = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            MainActor.assumeIsolated {
                guard let self, !self.isSeeking else { return }
                let seconds = time.seconds
                if seconds.isFinite {
                    self.currentTimeSeconds = max(0, seconds)
                }
                self.isPlaying = self.player.timeControlStatus == .playing
            }
        }
    }

    func openVideoPanel() {
        let panel = NSOpenPanel()
        panel.title = "选择本地视频"
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = [.movie, .mpeg4Movie, .quickTimeMovie, .avi]

        if panel.runModal() == .OK, let url = panel.url {
            loadVideo(url: url)
        }
    }

    func chooseOutputDirectoryPanel() {
        let panel = NSOpenPanel()
        panel.title = "选择图片保存目录"
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.directoryURL = settings.customDirectoryURL

        if panel.runModal() == .OK, let url = panel.url {
            settings.customDirectoryURL = url
            settings.directoryMode = .custom
        }
    }

    func openOutputDirectoryInFinder() {
        let directory = settings.resolvedOutputDirectory(for: videoURL)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        NSWorkspace.shared.open(directory)
    }

    func revealInFinder(_ url: URL) {
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    func loadVideo(url: URL) {
        errorMessage = nil
        isLoading = true
        player.pause()
        isPlaying = false
        thumbnailTask?.cancel()
        timelineThumbnails = []

        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
            self.endObserver = nil
        }

        let asset = AVURLAsset(url: url)

        Task { [weak self] in
            guard let self else { return }
            do {
                let loadedMetadata = try await FrameExtractor.loadMetadata(for: asset)
                let item = AVPlayerItem(asset: asset)

                self.currentAsset = asset
                self.videoURL = url
                self.metadata = loadedMetadata
                self.currentTimeSeconds = 0
                self.player.replaceCurrentItem(with: item)
                self.isLoading = false

                self.endObserver = NotificationCenter.default.addObserver(
                    forName: .AVPlayerItemDidPlayToEndTime,
                    object: item,
                    queue: .main
                ) { [weak self] _ in
                    MainActor.assumeIsolated {
                        self?.isPlaying = false
                    }
                }

                self.thumbnailTask = Task { [weak self] in
                    let thumbs = await Task.detached(priority: .utility) {
                        await FrameExtractor.generateTimelineThumbnails(
                            from: asset,
                            durationSeconds: loadedMetadata.durationSeconds,
                            count: 14,
                            maxPixelWidth: 320
                        )
                    }.value
                    if !Task.isCancelled {
                        self?.timelineThumbnails = thumbs
                    }
                }
            } catch {
                self.isLoading = false
                self.errorMessage = error.localizedDescription
            }
        }
    }

    func togglePlayPause() {
        guard hasVideo else { return }
        if isPlaying {
            player.pause()
            isPlaying = false
        } else {
            if durationSeconds > 0, currentTimeSeconds >= durationSeconds - 0.05 {
                seek(to: 0)
            }
            player.play()
            isPlaying = true
        }
    }

    func pause() {
        if isPlaying {
            player.pause()
            isPlaying = false
        }
    }

    func stepFrame(by count: Int) {
        guard let metadata else { return }
        pause()
        let delta = Double(count) * metadata.frameDurationSeconds
        let target = clampTime(currentTimeSeconds + delta)
        seek(to: target)
    }

    func jump(bySeconds delta: Double) {
        guard hasVideo else { return }
        let target = clampTime(currentTimeSeconds + delta)
        seek(to: target)
    }

    func seek(to seconds: Double) {
        guard hasVideo else { return }
        let clamped = clampTime(seconds)
        currentTimeSeconds = clamped
        let targetTime = CMTime(seconds: clamped, preferredTimescale: 600)

        if isSeeking {
            pendingSeekTime = targetTime
            return
        }
        performSeek(to: targetTime)
    }

    private func performSeek(to time: CMTime) {
        isSeeking = true
        player.seek(to: time, toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if let nextTime = self.pendingSeekTime {
                    self.pendingSeekTime = nil
                    self.performSeek(to: nextTime)
                } else {
                    self.isSeeking = false
                    let actual = self.player.currentTime().seconds
                    if actual.isFinite {
                        self.currentTimeSeconds = max(0, actual)
                    }
                }
            }
        }
    }

    func captureAndSaveCurrentFrame() {
        guard let asset = currentAsset, let videoURL, hasVideo, !isCapturing else { return }

        let captureTime = player.currentTime()
        let captureSeconds = captureTime.seconds.isFinite ? max(0, captureTime.seconds) : currentTimeSeconds
        let config = settings.makeConfiguration(for: videoURL)

        isCapturing = true
        triggerShutterFlash()

        Task { [weak self] in
            do {
                let record = try await Task.detached(priority: .userInitiated) {
                    let cgImage = try await FrameExtractor.extractFrame(from: asset, at: captureTime)
                    let savedURL = try FrameExtractor.saveFrame(
                        cgImage,
                        videoURL: videoURL,
                        atSeconds: captureSeconds,
                        config: config
                    )
                    let thumbnail = FrameExtractor.makeThumbnail(from: cgImage, maxPixelDimension: 480)
                    return SavedFrameRecord(
                        fileURL: savedURL,
                        timestampSeconds: captureSeconds,
                        formattedTimestamp: FrameExtractor.formatTimestamp(captureSeconds),
                        thumbnail: thumbnail
                    )
                }.value

                guard let self else { return }
                self.isCapturing = false
                self.savedFrames.insert(record, at: 0)
                self.showToast("已保存 \(record.fileURL.lastPathComponent)", fileURL: record.fileURL)
            } catch {
                guard let self else { return }
                self.isCapturing = false
                self.errorMessage = "保存失败：\(error.localizedDescription)"
            }
        }
    }

    func copyCurrentFrameToClipboard() {
        guard let asset = currentAsset, hasVideo, !isCapturing else { return }
        let captureTime = player.currentTime()
        isCapturing = true
        triggerShutterFlash()

        Task { [weak self] in
            do {
                let cgImage = try await Task.detached(priority: .userInitiated) {
                    try await FrameExtractor.extractFrame(from: asset, at: captureTime)
                }.value

                guard let self else { return }
                let nsImage = NSImage(
                    cgImage: cgImage,
                    size: NSSize(width: cgImage.width, height: cgImage.height)
                )
                let pasteboard = NSPasteboard.general
                pasteboard.clearContents()
                pasteboard.writeObjects([nsImage])

                self.isCapturing = false
                self.showToast("已复制当前帧到剪贴板", fileURL: nil)
            } catch {
                guard let self else { return }
                self.isCapturing = false
                self.errorMessage = "复制失败：\(error.localizedDescription)"
            }
        }
    }

    func clearSavedHistory() {
        savedFrames.removeAll()
    }

    private func triggerShutterFlash() {
        shutterFlash = true
        Task {
            try? await Task.sleep(for: .milliseconds(120))
            shutterFlash = false
        }
    }

    private func showToast(_ message: String, fileURL: URL?) {
        toastTask?.cancel()
        toastMessage = message
        lastSavedURL = fileURL
        toastTask = Task {
            try? await Task.sleep(for: .seconds(3.2))
            if !Task.isCancelled {
                withAnimation(.easeOut(duration: 0.25)) {
                    toastMessage = nil
                }
            }
        }
    }

    private func clampTime(_ seconds: Double) -> Double {
        guard durationSeconds > 0 else { return 0 }
        return min(max(seconds, 0), durationSeconds)
    }
}
