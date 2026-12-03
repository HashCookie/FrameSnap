import FrameSnapCore
import SwiftUI

struct TimelineScrubber: View {
    let currentTime: Double
    let duration: Double
    let thumbnails: [CGImage]
    let onSeek: (Double) -> Void
    let onScrubStart: () -> Void

    @State private var isDragging = false
    @State private var dragTime: Double = 0
    @State private var hoverRatio: Double?

    private var displayedTime: Double {
        isDragging ? dragTime : currentTime
    }

    private var progress: Double {
        guard duration > 0 else { return 0 }
        return min(max(displayedTime / duration, 0), 1)
    }

    var body: some View {
        GeometryReader { geometry in
            let width = max(geometry.size.width, 1)
            let height = geometry.size.height
            let playheadX = CGFloat(progress) * width

            ZStack(alignment: .leading) {
                // 胶片缩略图底轨
                HStack(spacing: 0) {
                    if thumbnails.isEmpty {
                        Rectangle()
                            .fill(Color.primary.opacity(0.06))
                    } else {
                        ForEach(Array(thumbnails.enumerated()), id: \.offset) { _, image in
                            Image(decorative: image, scale: 2.0)
                                .interpolation(.high)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(
                                    width: width / CGFloat(thumbnails.count),
                                    height: height
                                )
                                .clipped()
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.14), lineWidth: 0.5)
                )

                // 悬停预览细线
                if let hoverRatio, !isDragging {
                    let hoverX = CGFloat(hoverRatio) * width
                    Rectangle()
                        .fill(Color.white.opacity(0.55))
                        .frame(width: 1, height: height - 2)
                        .shadow(color: .black.opacity(0.45), radius: 1)
                        .position(x: min(max(hoverX, 1), width - 1), y: height / 2)
                        .allowsHitTesting(false)
                }

                // 锐利白色播放头（白芯 + 细微暗边，在亮/暗画面都清晰可辨）
                VStack(spacing: 0) {
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(Color.white)
                        .overlay(
                            RoundedRectangle(cornerRadius: 2, style: .continuous)
                                .strokeBorder(Color.black.opacity(0.35), lineWidth: 0.5)
                        )
                        .frame(width: 8, height: 5)
                    Rectangle()
                        .fill(Color.white)
                        .overlay(
                            Rectangle()
                                .stroke(Color.black.opacity(0.3), lineWidth: 0.5)
                        )
                        .frame(width: 2.5)
                }
                .shadow(color: .black.opacity(0.4), radius: 2, y: 0.5)
                .frame(height: height + 4)
                .position(x: min(max(playheadX, 2), width - 2), y: height / 2)
                .allowsHitTesting(false)

                // 拖动或悬停时的原生材质时间气泡
                if isDragging || hoverRatio != nil {
                    let bubbleRatio = isDragging ? progress : (hoverRatio ?? progress)
                    let bubbleTime = isDragging ? displayedTime : (bubbleRatio * duration)
                    let bubbleX = CGFloat(bubbleRatio) * width

                    Text(FrameExtractor.formatTimestamp(bubbleTime))
                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(.regularMaterial, in: Capsule())
                        .overlay(
                            Capsule()
                                .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5)
                        )
                        .shadow(color: .black.opacity(0.16), radius: 4, y: 2)
                        .position(
                            x: min(max(bubbleX, 42), width - 42),
                            y: -16
                        )
                        .allowsHitTesting(false)
                }
            }
            .contentShape(Rectangle())
            .onContinuousHover { phase in
                switch phase {
                case .active(let location):
                    hoverRatio = min(max(location.x / width, 0), 1)
                case .ended:
                    hoverRatio = nil
                }
            }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        if !isDragging {
                            isDragging = true
                            onScrubStart()
                        }
                        let ratio = min(max(value.location.x / width, 0), 1)
                        let target = ratio * duration
                        dragTime = target
                        onSeek(target)
                    }
                    .onEnded { value in
                        let ratio = min(max(value.location.x / width, 0), 1)
                        let target = ratio * duration
                        dragTime = target
                        onSeek(target)
                        isDragging = false
                    }
            )
        }
        .frame(height: 46)
    }
}

struct TransportIconButton: View {
    let systemName: String
    let iconSize: CGFloat
    let frameSize: CGFloat
    let helpText: String
    let action: () -> Void

    @State private var isHovering = false

    init(
        systemName: String,
        iconSize: CGFloat = 14,
        frameSize: CGFloat = 30,
        helpText: String,
        action: @escaping () -> Void
    ) {
        self.systemName = systemName
        self.iconSize = iconSize
        self.frameSize = frameSize
        self.helpText = helpText
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: iconSize, weight: .medium))
                .foregroundStyle(.primary)
                .frame(width: frameSize, height: frameSize)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(isHovering ? Color.primary.opacity(0.08) : .clear)
                )
                .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovering = hovering
        }
        .help(helpText)
    }
}
