import AppKit
import FrameSnapCore
import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @Bindable var viewModel: VideoPlayerViewModel

    @State private var isDropTargeted = false
    @State private var showExportPopover = false
    @State private var showInspector = false
    @State private var keyMonitor: Any?

    private var windowTitle: String {
        viewModel.videoURL?.lastPathComponent ?? "FrameSnap"
    }

    private var windowSubtitle: String {
        guard let meta = viewModel.metadata else { return "" }
        return "\(meta.resolutionText) · \(meta.fpsText)"
    }

    private var exportButtonLabel: String {
        switch viewModel.settings.format {
        case .png:
            return "PNG"
        case .jpg:
            return "JPG \(Int((viewModel.settings.jpegQuality * 100).rounded()))%"
        }
    }

    var body: some View {
        ZStack {
            if viewModel.hasVideo {
                videoWorkspace
            } else {
                emptyDropZone
            }

            if viewModel.isLoading {
                ProgressView("正在加载视频…")
                    .controlSize(.regular)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 14)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            if isDropTargeted {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.accentColor, style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
                    .background(
                        Color.accentColor.opacity(0.06)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    )
                    .padding(14)
                    .allowsHitTesting(false)
            }
        }
        .frame(minWidth: 820, minHeight: 560)
        .navigationTitle(windowTitle)
        .navigationSubtitle(windowSubtitle)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    viewModel.openVideoPanel()
                } label: {
                    Label("打开视频", systemImage: "folder")
                }
                .help("打开本地视频 (⌘O)")

                Button {
                    showExportPopover.toggle()
                } label: {
                    Text(exportButtonLabel)
                        .font(.system(size: 12, weight: .medium).monospacedDigit())
                }
                .help("导出格式与保存位置")
                .popover(isPresented: $showExportPopover, arrowEdge: .bottom) {
                    ExportSettingsPopover(
                        settings: viewModel.settings,
                        currentVideoURL: viewModel.videoURL,
                        onChooseFolder: { viewModel.chooseOutputDirectoryPanel() },
                        onOpenFolder: { viewModel.openOutputDirectoryInFinder() }
                    )
                }

                Button {
                    showInspector.toggle()
                } label: {
                    Label("已保存", systemImage: "sidebar.right")
                }
                .help(showInspector ? "隐藏已保存列表" : "显示已保存列表")
            }
        }
        .inspector(isPresented: $showInspector) {
            SavedFramesInspectorView(
                records: viewModel.savedFrames,
                onRevealInFinder: { viewModel.revealInFinder($0) },
                onOpenOutputDirectory: { viewModel.openOutputDirectoryInFinder() },
                onClearHistory: { viewModel.clearSavedHistory() }
            )
        }
        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted, perform: handleDrop(providers:))
        .onAppear(perform: installKeyMonitor)
        .onDisappear(perform: removeKeyMonitor)
        .alert(
            "无法完成操作",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )
        ) {
            Button("好", role: .cancel) { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    // MARK: - Empty State (Native, Minimal)

    private var emptyDropZone: some View {
        VStack(spacing: 14) {
            Image(systemName: "film")
                .font(.system(size: 38, weight: .light))
                .foregroundStyle(.secondary)

            VStack(spacing: 4) {
                Text("拖入视频文件")
                    .font(.title3.weight(.medium))
                Text("支持 MP4、MOV、M4V")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Button("打开视频…") {
                viewModel.openVideoPanel()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.regular)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    // MARK: - Video Workspace

    private var videoWorkspace: some View {
        VStack(spacing: 0) {
            // 纯净视频画布
            ZStack(alignment: .topTrailing) {
                PlayerCanvasView(player: viewModel.player)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                // 细腻快门闪光反馈
                if viewModel.shutterFlash {
                    Color.white.opacity(0.22)
                        .allowsHitTesting(false)
                        .transition(.opacity)
                }

                // 右上角轻量毛玻璃提示（不遮挡视频中心）
                if let toast = viewModel.toastMessage {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                            .font(.system(size: 13))

                        Text(toast)
                            .font(.system(size: 12, weight: .medium))
                            .lineLimit(1)

                        if let fileURL = viewModel.lastSavedURL {
                            Button("显示") {
                                viewModel.revealInFinder(fileURL)
                            }
                            .buttonStyle(.link)
                            .font(.system(size: 12, weight: .medium))
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(.regularMaterial, in: Capsule())
                    .overlay(
                        Capsule()
                            .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5)
                    )
                    .padding(14)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .animation(.easeOut(duration: 0.12), value: viewModel.shutterFlash)
            .animation(.easeOut(duration: 0.2), value: viewModel.toastMessage)

            Divider()

            // 底部控制坞（自适应系统浅/深色）
            VStack(spacing: 10) {
                TimelineScrubber(
                    currentTime: viewModel.currentTimeSeconds,
                    duration: viewModel.durationSeconds,
                    thumbnails: viewModel.timelineThumbnails,
                    onSeek: { viewModel.seek(to: $0) },
                    onScrubStart: { viewModel.pause() }
                )

                HStack(spacing: 12) {
                    // 左侧：等宽数字时间码
                    HStack(spacing: 4) {
                        Text(FrameExtractor.formatTimestamp(viewModel.currentTimeSeconds))
                            .font(.system(size: 12, weight: .medium).monospacedDigit())
                            .foregroundStyle(.primary)
                        Text("/")
                            .font(.system(size: 11))
                            .foregroundStyle(.tertiary)
                        Text(FrameExtractor.formatTimestamp(viewModel.durationSeconds))
                            .font(.system(size: 12).monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    .frame(minWidth: 156, alignment: .leading)

                    Spacer()

                    // 中间：无边框原生媒体传输控制
                    HStack(spacing: 4) {
                        TransportIconButton(
                            systemName: "gobackward",
                            iconSize: 13,
                            frameSize: 28,
                            helpText: "快退 1 秒 (Shift + ←)"
                        ) {
                            viewModel.jump(bySeconds: -1.0)
                        }

                        TransportIconButton(
                            systemName: "backward.frame.fill",
                            iconSize: 13,
                            frameSize: 28,
                            helpText: "上一帧 (←)"
                        ) {
                            viewModel.stepFrame(by: -1)
                        }

                        TransportIconButton(
                            systemName: viewModel.isPlaying ? "pause.fill" : "play.fill",
                            iconSize: 16,
                            frameSize: 34,
                            helpText: "播放 / 暂停 (Space)"
                        ) {
                            viewModel.togglePlayPause()
                        }

                        TransportIconButton(
                            systemName: "forward.frame.fill",
                            iconSize: 13,
                            frameSize: 28,
                            helpText: "下一帧 (→)"
                        ) {
                            viewModel.stepFrame(by: 1)
                        }

                        TransportIconButton(
                            systemName: "goforward",
                            iconSize: 13,
                            frameSize: 28,
                            helpText: "快进 1 秒 (Shift + →)"
                        ) {
                            viewModel.jump(bySeconds: 1.0)
                        }
                    }

                    Spacer()

                    // 右侧：次要复制图标 + 唯一主 CTA
                    HStack(spacing: 8) {
                        TransportIconButton(
                            systemName: "doc.on.doc",
                            iconSize: 13,
                            frameSize: 28,
                            helpText: "复制当前帧到剪贴板 (⌘C)"
                        ) {
                            viewModel.copyCurrentFrameToClipboard()
                        }
                        .disabled(viewModel.isCapturing)

                        Button("保存当前帧") {
                            viewModel.captureAndSaveCurrentFrame()
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.regular)
                        .disabled(viewModel.isCapturing)
                        .help("瞬间保存当前帧 (S 或 ⌘S)")
                    }
                    .frame(minWidth: 156, alignment: .trailing)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 12)
            .background(Color(nsColor: .windowBackgroundColor))
        }
    }

    // MARK: - Drag & Drop

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first(where: { $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) }) else {
            return false
        }
        provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
            let url: URL?
            if let data = item as? Data {
                url = URL(dataRepresentation: data, relativeTo: nil)
            } else if let nsURL = item as? URL {
                url = nsURL
            } else {
                url = nil
            }
            if let url {
                Task { @MainActor in
                    viewModel.loadVideo(url: url)
                }
            }
        }
        return true
    }

    // MARK: - Keyboard Shortcuts

    private func installKeyMonitor() {
        removeKeyMonitor()
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            guard viewModel.hasVideo else { return event }
            if NSApp.keyWindow?.firstResponder is NSTextView {
                return event
            }

            let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            let hasCommand = flags.contains(.command)
            let hasShift = flags.contains(.shift)

            if !hasCommand {
                switch event.keyCode {
                case 49: // Space
                    viewModel.togglePlayPause()
                    return nil
                case 123: // Left Arrow
                    if hasShift {
                        viewModel.jump(bySeconds: -1.0)
                    } else {
                        viewModel.stepFrame(by: -1)
                    }
                    return nil
                case 124: // Right Arrow
                    if hasShift {
                        viewModel.jump(bySeconds: 1.0)
                    } else {
                        viewModel.stepFrame(by: 1)
                    }
                    return nil
                case 1: // S key
                    if !hasShift {
                        viewModel.captureAndSaveCurrentFrame()
                        return nil
                    }
                default:
                    break
                }
            }
            return event
        }
    }

    private func removeKeyMonitor() {
        if let keyMonitor {
            NSEvent.removeMonitor(keyMonitor)
            self.keyMonitor = nil
        }
    }
}
