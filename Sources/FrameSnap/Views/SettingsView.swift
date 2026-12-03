import AppKit
import FrameSnapCore
import SwiftUI

struct ExportSettingsPopover: View {
    @Bindable var settings: ExportSettingsStore
    let currentVideoURL: URL?
    let onChooseFolder: () -> Void
    let onOpenFolder: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // 格式
            VStack(alignment: .leading, spacing: 6) {
                Text("导出格式")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)

                Picker("导出格式", selection: $settings.format) {
                    ForEach(ImageFormat.allCases) { format in
                        Text(format.displayName).tag(format)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }

            // JPG 质量
            if settings.format == .jpg {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("图像质量")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(Int((settings.jpegQuality * 100).rounded()))%")
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(.primary)
                    }
                    Slider(value: $settings.jpegQuality, in: 0.5...1.0, step: 0.05)
                }
            }

            Divider()

            // 保存位置
            VStack(alignment: .leading, spacing: 8) {
                Text("保存位置")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)

                Picker("保存位置", selection: $settings.directoryMode) {
                    ForEach(OutputDirectoryMode.allCases) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
                .pickerStyle(.radioGroup)
                .labelsHidden()

                let resolvedURL = settings.resolvedOutputDirectory(for: currentVideoURL)
                HStack(spacing: 6) {
                    Image(systemName: "folder")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(abbreviatedPath(resolvedURL))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                .padding(.top, 2)

                HStack(spacing: 8) {
                    Button("更改文件夹…", action: onChooseFolder)
                        .controlSize(.small)
                    Spacer()
                    Button("在 Finder 中打开", action: onOpenFolder)
                        .controlSize(.small)
                }
                .padding(.top, 2)
            }
        }
        .padding(14)
        .frame(width: 260)
    }

    private func abbreviatedPath(_ url: URL) -> String {
        (url.path as NSString).abbreviatingWithTildeInPath
    }
}

struct SettingsView: View {
    @Bindable var settings: ExportSettingsStore
    let onChooseFolder: () -> Void
    let onOpenFolder: () -> Void

    var body: some View {
        Form {
            Section("图片导出") {
                Picker("默认格式", selection: $settings.format) {
                    ForEach(ImageFormat.allCases) { format in
                        Text(format.displayName).tag(format)
                    }
                }
                .pickerStyle(.segmented)

                if settings.format == .jpg {
                    LabeledContent("JPG 画质") {
                        HStack(spacing: 10) {
                            Slider(value: $settings.jpegQuality, in: 0.5...1.0, step: 0.05)
                            Text("\(Int((settings.jpegQuality * 100).rounded()))%")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                                .frame(width: 40, alignment: .trailing)
                        }
                    }
                }
            }

            Section("保存目录") {
                Picker("保存方式", selection: $settings.directoryMode) {
                    ForEach(OutputDirectoryMode.allCases) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }

                LabeledContent("当前目录") {
                    HStack(spacing: 8) {
                        Text((settings.customDirectoryURL.path as NSString).abbreviatingWithTildeInPath)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Button("选择…", action: onChooseFolder)
                        Button("打开", action: onOpenFolder)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 460, height: 260)
    }
}
