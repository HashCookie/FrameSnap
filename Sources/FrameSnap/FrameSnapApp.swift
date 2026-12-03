import AppKit
import SwiftUI

@main
struct FrameSnapApp: App {
    @State private var viewModel = VideoPlayerViewModel()

    init() {
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: viewModel)
        }
        .windowToolbarStyle(.unified)
        .defaultSize(width: 1060, height: 700)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("打开视频…") {
                    viewModel.openVideoPanel()
                }
                .keyboardShortcut("o", modifiers: .command)
            }

            CommandGroup(after: .newItem) {
                Button("保存当前帧") {
                    viewModel.captureAndSaveCurrentFrame()
                }
                .keyboardShortcut("s", modifiers: .command)
                .disabled(!viewModel.hasVideo || viewModel.isCapturing)

                Button("复制当前帧") {
                    viewModel.copyCurrentFrameToClipboard()
                }
                .keyboardShortcut("c", modifiers: .command)
                .disabled(!viewModel.hasVideo || viewModel.isCapturing)
            }
        }

        Settings {
            SettingsView(
                settings: viewModel.settings,
                onChooseFolder: { viewModel.chooseOutputDirectoryPanel() },
                onOpenFolder: { viewModel.openOutputDirectoryInFinder() }
            )
        }
    }
}
