import AppKit
import SwiftUI

struct TransportTimelineView: View {
    @Bindable var vm: SnapViewModel
    var l10n = L10nStore.shared

    var body: some View {
        VStack(spacing: 10) {
            FlatMatCard(padding: 10, spacing: 9) {
                // Barre de transport strictement sur 1 seule ligne
                HStack(spacing: 8) {
                    HStack(spacing: 4) {
                        Text(TimecodeFormatter.full(vm.currentTime))
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundStyle(SandFlatTheme.textPrimary)
                        Text("/ \(TimecodeFormatter.short(vm.duration))")
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .foregroundStyle(SandFlatTheme.textSecondary)
                    }
                    .monospacedDigit()
                    .lineLimit(1)

                    Spacer(minLength: 4)

                    HStack(spacing: 4) {
                        Button("-1s") { vm.stepSeconds(-1) }
                            .buttonStyle(FlatMatButtonStyle(kind: .subtle, height: 28, horizontalPadding: 8))
                        Button {
                            vm.stepFrames(-1)
                        } label: {
                            HStack(spacing: 3) {
                                MonoIcon(name: "backward.frame.fill", size: 10)
                                Text("-1f")
                            }
                        }
                        .buttonStyle(FlatMatButtonStyle(kind: .subtle, height: 28, horizontalPadding: 8))

                        Button {
                            vm.togglePlay()
                        } label: {
                            HStack(spacing: 5) {
                                MonoIcon(name: vm.isPlaying ? "pause.fill" : "play.fill", size: 11)
                                Text(vm.isPlaying ? l10n.t("pause") : l10n.t("play"))
                            }
                        }
                        .buttonStyle(FlatMatButtonStyle(kind: .primary, height: 28, horizontalPadding: 11))

                        Button {
                            vm.stepFrames(1)
                        } label: {
                            HStack(spacing: 3) {
                                Text("+1f")
                                MonoIcon(name: "forward.frame.fill", size: 10)
                            }
                        }
                        .buttonStyle(FlatMatButtonStyle(kind: .subtle, height: 28, horizontalPadding: 8))
                        Button("+1s") { vm.stepSeconds(1) }
                            .buttonStyle(FlatMatButtonStyle(kind: .subtle, height: 28, horizontalPadding: 8))
                    }
                    .disabled(vm.activeVideo == nil)

                    Spacer(minLength: 4)

                    HStack(spacing: 4) {
                        Button("[ In") { vm.markIn() }
                            .buttonStyle(FlatMatButtonStyle(kind: .subtle, height: 28, horizontalPadding: 8))
                        Button("Out ]") { vm.markOut() }
                            .buttonStyle(FlatMatButtonStyle(kind: .subtle, height: 28, horizontalPadding: 8))
                    }
                    .disabled(vm.activeVideo == nil)
                }

                // Timeline pellicule unifiée + barre de plage In/Out
                VStack(spacing: 6) {
                    GeometryReader { geo in
                        let w = max(1, geo.size.width)
                        let ratio = vm.duration > 0 ? max(0, min(1, vm.currentTime / vm.duration)) : 0
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous)
                                .fill(SandFlatTheme.subSurface)

                            if !vm.filmstrip.isEmpty {
                                HStack(spacing: 1) {
                                    ForEach(Array(vm.filmstrip.enumerated()), id: \.offset) { _, img in
                                        // La vignette prend sa case, jamais l'inverse (sinon la pellicule déborde).
                                        Color.clear
                                            .overlay {
                                                Image(nsImage: img)
                                                    .resizable()
                                                    .aspectRatio(contentMode: .fill)
                                            }
                                            .clipped()
                                    }
                                }
                                .clipShape(RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous))
                            }

                            ZStack(alignment: .topLeading) {
                                Rectangle()
                                    .fill(SandFlatTheme.accent)
                                    .frame(width: 2)
                                RoundedRectangle(cornerRadius: 2, style: .continuous)
                                    .fill(SandFlatTheme.accent)
                                    .frame(width: 10, height: 6)
                                    .offset(x: -4)
                            }
                            .offset(x: CGFloat(ratio) * (w - 2))
                        }
                        .overlay(
                            RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous)
                                .strokeBorder(SandFlatTheme.border, lineWidth: 1)
                        )
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    guard vm.duration > 0 else { return }
                                    let p = max(0, min(1, value.location.x / w))
                                    vm.seek(to: Double(p) * vm.duration)
                                }
                        )
                    }
                    .frame(height: 42)

                    GeometryReader { geo in
                        let w = max(1, geo.size.width)
                        let inRatio = vm.duration > 0 ? max(0, min(1, vm.inTime / vm.duration)) : 0
                        let outRatio = vm.duration > 0 ? max(inRatio, min(1, vm.outTime / vm.duration)) : 1
                        let curRatio = vm.duration > 0 ? max(0, min(1, vm.currentTime / vm.duration)) : 0

                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous)
                                .fill(SandFlatTheme.subSurface)
                                .frame(height: 8)
                                .overlay(
                                    RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous)
                                        .strokeBorder(SandFlatTheme.border, lineWidth: 1)
                                )

                            Rectangle()
                                .fill(SandFlatTheme.accent.opacity(0.35))
                                .overlay(alignment: .leading) {
                                    Rectangle().fill(SandFlatTheme.accent).frame(width: 2)
                                }
                                .overlay(alignment: .trailing) {
                                    Rectangle().fill(SandFlatTheme.accent).frame(width: 2)
                                }
                                .frame(width: max(4, CGFloat(outRatio - inRatio) * w), height: 8)
                                .offset(x: CGFloat(inRatio) * w)

                            RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous)
                                .fill(SandFlatTheme.accent)
                                .frame(width: 14, height: 14)
                                .overlay(
                                    RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous)
                                        .strokeBorder(Color.white, lineWidth: 2)
                                )
                                .shadow(color: Color.black.opacity(0.35), radius: 2, y: 1)
                                .offset(x: max(0, min(w - 14, CGFloat(curRatio) * w - 7)))
                        }
                        .frame(height: 14)
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    guard vm.duration > 0 else { return }
                                    let p = max(0, min(1, value.location.x / w))
                                    vm.seek(to: Double(p) * vm.duration)
                                }
                        )
                    }
                    .frame(height: 12)

                    HStack {
                        Text("In: \(TimecodeFormatter.full(vm.inTime))")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(SandFlatTheme.textSecondary)
                        Spacer()
                        Text(l10n.t("range.hint"))
                            .font(.system(size: 11))
                            .foregroundStyle(SandFlatTheme.textMuted)
                            .lineLimit(1)
                        Spacer()
                        Text("Out: \(TimecodeFormatter.full(vm.outTime))")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(SandFlatTheme.textSecondary)
                    }
                    .monospacedDigit()
                }
            }

            // Pellicule des captures récentes (visible en mode Banc Complet et Cinéma Express)
            if vm.layout != .studio {
                FlatMatCard(padding: 9, spacing: 7) {
                    HStack {
                        FlatMatSectionHeader(title: l10n.t("captures.recent"))
                        Spacer()
                        Text("\(vm.recentCaptures.count)")
                            .font(.system(size: 10.5, weight: .bold))
                            .monospacedDigit()
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .foregroundStyle(SandFlatTheme.textSecondary)
                            .background(SandFlatTheme.subSurface, in: RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous))
                    }

                    if vm.recentCaptures.isEmpty {
                        Text("—")
                            .font(.system(size: 11.5))
                            .foregroundStyle(SandFlatTheme.textMuted)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.vertical, 8)
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(vm.recentCaptures) { item in
                                    Button {
                                        NSWorkspace.shared.activateFileViewerSelecting([item.fileURL])
                                    } label: {
                                        VStack(spacing: 3) {
                                            Image(nsImage: item.thumbnail)
                                                .resizable()
                                                .aspectRatio(contentMode: .fill)
                                                .frame(width: 96, height: 54)
                                                .clipped()
                                            HStack {
                                                Text(item.timecode)
                                                Spacer()
                                                Text(item.format.rawValue)
                                                    .fontWeight(.bold)
                                            }
                                            .font(.system(size: 9.5, design: .monospaced))
                                            .foregroundStyle(SandFlatTheme.textSecondary)
                                            .padding(.horizontal, 5)
                                            .padding(.bottom, 4)
                                        }
                                        .frame(width: 96)
                                        .background(SandFlatTheme.sidebarSurface, in: RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous))
                                    }
                                    .buttonStyle(.plain)
                                    .help(l10n.t("captures.reveal"))
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
