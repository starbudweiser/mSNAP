import AVFoundation
import AppKit
import SwiftUI

struct PlayerStageView: View {
    @Bindable var vm: SnapViewModel
    var l10n = L10nStore.shared

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous)
                .fill(SandFlatTheme.mediaSurface)
                .overlay(
                    RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous)
                        .strokeBorder(SandFlatTheme.border, lineWidth: 1)
                )

            if let player = vm.player, let video = vm.activeVideo {
                GeometryReader { geo in
                    // Cadre réellement occupé par l'image : l'aperçu, la grille et le curseur Avant/Après s'y alignent.
                    let shown = Self.fittedSize(width: video.width, height: video.height, transform: vm.transform, in: geo.size)
                    let turned = vm.transform.degrees % 180 != 0
                    ZStack {
                        VideoPlayerSurface(player: player)
                            // Au quart de tour, la couche est posée « couchée » pour tenir entière après rotation.
                            .frame(width: turned ? shown.height : shown.width, height: turned ? shown.width : shown.height)
                            .rotationEffect(.degrees(Double(vm.transform.degrees)))
                            .scaleEffect(
                                x: vm.transform.flipHorizontal ? -1 : 1,
                                y: vm.transform.flipVertical ? -1 : 1
                            )

                        if vm.uhdEnabled && vm.uhdSplitEnabled && !vm.isPlaying, let preview = vm.splitPreviewImage {
                            Image(nsImage: preview)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: shown.width, height: shown.height)
                        }

                        if vm.showGrid {
                            RuleOfThirdsGrid()
                                .frame(width: shown.width, height: shown.height)
                        }

                        if vm.uhdEnabled && vm.uhdSplitEnabled && !vm.isPlaying {
                            UHDSplitOverlay(ratio: $vm.uhdSplitRatio, width: shown.width)
                                .frame(width: shown.width, height: shown.height)
                        }
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                }
                .clipShape(RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous))

                // Surimpressions informatives discrètes aux 4 coins
                VStack {
                    HStack {
                        overlayPill(text: video.title, accent: false)
                        Spacer()
                        if vm.uhdEnabled && vm.uhdSplitEnabled && !vm.isPlaying {
                            Text("\(l10n.t("uhd.badge.raw")) (\(vm.uhdScale.rawValue)×)")
                                .font(.system(size: 10.5, weight: .bold))
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .foregroundStyle(SandFlatTheme.uhdOnAccent)
                                .background(SandFlatTheme.uhdAccent, in: RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous))
                            Spacer()
                        }
                        let turned = vm.transform.degrees % 180 != 0
                        let factor = vm.uhdEnabled ? vm.uhdScale.rawValue : 1
                        let outW = (turned ? video.height : video.width) * factor
                        let outH = (turned ? video.width : video.height) * factor
                        let dimText = vm.uhdEnabled
                            ? "\(video.width)×\(video.height) → \(outW)×\(outH)"
                            : "\(outW)×\(outH)"
                        overlayPill(text: dimText, accent: vm.uhdEnabled)
                    }
                    Spacer()
                    HStack {
                        overlayPill(
                            text: "\(TimecodeFormatter.full(vm.currentTime)) · #\(String(format: "%04d", vm.currentFrameIndex))",
                            accent: false,
                            monospaced: true
                        )
                        Spacer()
                        if !vm.recentCaptures.isEmpty {
                            overlayPill(text: l10n.tf("captures.count", vm.recentCaptures.count), accent: false)
                        }
                    }
                }
                .padding(10)
                .allowsHitTesting(false)
            } else {
                emptyState
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// Taille de l'image affichée, rotation comprise, ajustée dans la scène.
    static func fittedSize(width: Int, height: Int, transform: VideoTransform, in stage: CGSize) -> CGSize {
        let turned = transform.degrees % 180 != 0
        let w = CGFloat(max(1, turned ? height : width))
        let h = CGFloat(max(1, turned ? width : height))
        let ratio = min(stage.width / w, stage.height / h)
        return CGSize(width: w * ratio, height: h * ratio)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            MonoIcon(name: "film.stack", size: 36, weight: .regular)
                .foregroundStyle(Color.white.opacity(0.45))
            Text(l10n.t("empty.title"))
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.9))
            Text(l10n.t("empty.sub"))
                .font(.system(size: 12))
                .foregroundStyle(Color.white.opacity(0.55))
            HStack(spacing: 8) {
                Button {
                    vm.openFilePicker()
                } label: {
                    Label {
                        Text(l10n.t("open.file"))
                    } icon: {
                        MonoIcon(name: "folder")
                    }
                }
                .buttonStyle(FlatMatButtonStyle(kind: .snap))

                Button {
                    vm.openPhotosSheet()
                } label: {
                    Label {
                        Text(l10n.t("open.photos"))
                    } icon: {
                        MonoIcon(name: "photo.on.rectangle")
                    }
                }
                .buttonStyle(FlatMatButtonStyle(kind: .subtle))

                Button {
                    vm.showHTTPModal = true
                } label: {
                    Label {
                        Text(l10n.t("open.http"))
                    } icon: {
                        MonoIcon(name: "globe")
                    }
                }
                .buttonStyle(FlatMatButtonStyle(kind: .subtle))
            }
            .padding(.top, 4)
        }
        .padding(24)
    }

    private func overlayPill(text: String, accent: Bool, monospaced: Bool = false) -> some View {
        Text(text)
            .font(monospaced ? .system(size: 11.5, weight: .semibold, design: .monospaced) : .system(size: 11.5, weight: .semibold))
            .monospacedDigit()
            .lineLimit(1)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .foregroundStyle(accent ? SandFlatTheme.accent : Color.white.opacity(0.92))
            .background(Color(red: 16/255, green: 16/255, blue: 20/255, opacity: 0.76), in: RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
            )
    }
}

private struct RuleOfThirdsGrid: View {
    var body: some View {
        GeometryReader { geo in
            Path { p in
                let w = geo.size.width
                let h = geo.size.height
                for i in 1...2 {
                    let x = w * CGFloat(i) / 3.0
                    let y = h * CGFloat(i) / 3.0
                    p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x, y: h))
                    p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: w, y: y))
                }
            }
            .stroke(Color.white.opacity(0.24), lineWidth: 1)
        }
        .allowsHitTesting(false)
    }
}

private struct UHDSplitOverlay: View {
    @Binding var ratio: Double
    let width: CGFloat

    var body: some View {
        let x = max(20, min(width - 20, CGFloat(ratio) * width))
        ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(SandFlatTheme.accent)
                .frame(width: 2)
                .offset(x: x - 1)
            RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous)
                .fill(SandFlatTheme.accent)
                .frame(width: 22, height: 22)
                .overlay {
                    MonoIcon(name: "arrow.left.and.right", size: 10, weight: .bold)
                        .foregroundStyle(.white)
                }
                .position(x: x, y: 140)
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { val in
                            ratio = max(0.05, min(0.95, Double(val.location.x / max(1, width))))
                        }
                )
        }
    }
}

private struct VideoPlayerSurface: NSViewRepresentable {
    let player: AVPlayer

    func makeNSView(context: Context) -> PlayerContainerView {
        let v = PlayerContainerView()
        v.playerLayer.player = player
        return v
    }

    func updateNSView(_ nsView: PlayerContainerView, context: Context) {
        if nsView.playerLayer.player !== player {
            nsView.playerLayer.player = player
        }
    }
}

private final class PlayerContainerView: NSView {
    let playerLayer = AVPlayerLayer()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        playerLayer.videoGravity = .resizeAspect
        layer?.addSublayer(playerLayer)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        playerLayer.frame = bounds
        CATransaction.commit()
    }
}
