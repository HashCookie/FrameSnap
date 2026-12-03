import FrameSnapCore
import SwiftUI

struct SavedFramesInspectorView: View {
    let records: [SavedFrameRecord]
    let onRevealInFinder: (URL) -> Void
    let onOpenOutputDirectory: () -> Void
    let onClearHistory: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            // 顶部极简标题行
            HStack {
                Text("已保存")
                    .font(.headline)
                if !records.isEmpty {
                    Text("\(records.count)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1)
                        .background(Color.primary.opacity(0.07), in: Capsule())
                }
                Spacer()

                Button {
                    onOpenOutputDirectory()
                } label: {
                    Image(systemName: "folder")
                }
                .buttonStyle(.borderless)
                .help("在 Finder 中打开输出目录")

                if !records.isEmpty {
                    Button {
                        onClearHistory()
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.borderless)
                    .help("清空本次列表（不删除本地文件）")
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)

            Divider()

            if records.isEmpty {
                ContentUnavailableView(
                    "暂无已保存帧",
                    systemImage: "photo.on.rectangle",
                    description: Text("按 S 或点击「保存当前帧」即可瞬间保存。")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(records) { record in
                            SavedFrameRow(
                                record: record,
                                onReveal: { onRevealInFinder(record.fileURL) }
                            )
                        }
                    }
                    .padding(12)
                }
            }
        }
        .inspectorColumnWidth(min: 220, ideal: 256, max: 320)
    }
}

private struct SavedFrameRow: View {
    let record: SavedFrameRecord
    let onReveal: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: onReveal) {
            VStack(alignment: .leading, spacing: 6) {
                ZStack {
                    Color.black.opacity(0.06)
                    Image(decorative: record.thumbnail, scale: 2.0)
                        .interpolation(.high)
                        .resizable()
                        .scaledToFit()
                }
                .frame(maxWidth: .infinity)
                .frame(height: 148)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5)
                )

                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(record.formattedTimestamp)
                        .font(.caption.weight(.medium).monospacedDigit())
                        .foregroundStyle(.primary)

                    Spacer()

                    Text(record.fileURL.pathExtension.uppercased())
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                }

                Text(record.fileURL.lastPathComponent)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .padding(8)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isHovering ? Color.primary.opacity(0.06) : Color.primary.opacity(0.03))
            )
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
        .help("点击在 Finder 中显示")
        .contextMenu {
            Button("在 Finder 中显示", action: onReveal)
        }
    }
}
