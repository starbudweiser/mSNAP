import SwiftUI

struct InspectorView: View {
    @Bindable var vm: SnapViewModel
    var l10n = L10nStore.shared

    var body: some View {
        VStack(spacing: 12) {
            // Onglets de l'inspecteur
            HStack(spacing: 3) {
                ForEach(InspectorTab.allCases) { tab in
                    Button {
                        vm.inspectorTab = tab
                    } label: {
                        Text(tabTitle(tab))
                            .font(.system(size: 11, weight: .semibold))
                            .lineLimit(1)
                            .frame(maxWidth: .infinity)
                            .frame(height: 26)
                            .foregroundStyle(vm.inspectorTab == tab ? SandFlatTheme.textPrimary : SandFlatTheme.textSecondary)
                            .background(
                                vm.inspectorTab == tab ? SandFlatTheme.panelSurface : Color.clear,
                                in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .background(SandFlatTheme.subSurface, in: RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous))

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 12) {
                    switch vm.inspectorTab {
                    case .capture:
                        captureTab
                    case .batch:
                        batchTab
                    case .gif:
                        gifTab
                    case .exif:
                        exifTab
                    }
                }
            }
        }
        .padding(12)
        .frame(width: 320)
        .frame(maxHeight: .infinity)
        .background(SandFlatTheme.sidebarSurface)
    }

    // MARK: - Onglet Capture

    private var captureTab: some View {
        VStack(spacing: 12) {
            FlatMatCard {
                FlatMatSectionHeader(title: l10n.t("format.title"))

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 4), spacing: 5) {
                    ForEach(ImageExportFormat.allCases) { fmt in
                        pillButton(
                            title: fmt.rawValue,
                            selected: vm.exportFormat == fmt
                        ) {
                            vm.exportFormat = fmt
                        }
                    }
                }

                HStack {
                    labelText(l10n.t("quality"))
                    Spacer()
                    Text("\(Int((vm.jpegQuality * 100).rounded())) %")
                        .font(.system(size: 11.5, weight: .bold))
                        .monospacedDigit()
                }
                Slider(value: $vm.jpegQuality, in: 0.5...1.0, step: 0.05)
                    .tint(SandFlatTheme.accent)
                    .opacity(vm.exportFormat.supportsQuality ? 1 : 0.45)
                    .disabled(!vm.exportFormat.supportsQuality)

                Toggle(isOn: $vm.keepNativeResolution) {
                    labelText(l10n.t("native.res"))
                }
                .toggleStyle(FlatMatSwitchStyle())

                Toggle(isOn: $vm.copyToClipboard) {
                    labelText(l10n.t("copy.clipboard"))
                }
                .toggleStyle(FlatMatSwitchStyle())
            }

            // Carte Ultra HD pastel sans contour avec couleurs de contraste
            FlatMatCard(background: SandFlatTheme.uhdSurface) {
                HStack {
                    FlatMatSectionHeader(title: l10n.t("uhd.title"), color: SandFlatTheme.uhdTitle)
                    Spacer()
                    Text("COREML")
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .foregroundStyle(SandFlatTheme.uhdOnAccent)
                        .background(SandFlatTheme.uhdAccent, in: RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous))
                }

                Toggle(isOn: $vm.uhdEnabled) {
                    Text(l10n.t("uhd.enable"))
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(SandFlatTheme.uhdLabel)
                        .lineLimit(1)
                }
                .toggleStyle(FlatMatSwitchStyle(offColor: SandFlatTheme.uhdToggleOff, onColor: SandFlatTheme.uhdAccent))

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 3), spacing: 5) {
                    uhdScalePill(.crisp1x, title: l10n.t("uhd.1x"))
                    uhdScalePill(.uhd2x, title: l10n.t("uhd.2x"))
                    uhdScalePill(.studio4x, title: l10n.t("uhd.4x"))
                }
                .opacity(vm.uhdEnabled ? 1 : 0.45)
                .disabled(!vm.uhdEnabled)

                HStack {
                    Text(l10n.t("uhd.engine"))
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(SandFlatTheme.uhdLabel)
                        .lineLimit(1)
                    Spacer()
                    Text(vm.isCoreMLReady ? (vm.uhdScale == .studio4x ? "Nomos Photo 4× · ANE" : "Nomos SPAN 2× · ANE") : "CoreImage · Metal")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(SandFlatTheme.uhdValue)
                        .lineLimit(1)
                }

                Toggle(isOn: $vm.uhdSplitEnabled) {
                    Text(l10n.t("uhd.split"))
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(SandFlatTheme.uhdLabel)
                        .lineLimit(1)
                }
                .toggleStyle(FlatMatSwitchStyle(offColor: SandFlatTheme.uhdToggleOff, onColor: SandFlatTheme.uhdAccent))
                .disabled(!vm.uhdEnabled)
            }

            FlatMatCard {
                HStack {
                    FlatMatSectionHeader(title: l10n.t("transform.title"))
                    Spacer()
                    if !vm.transform.isIdentity {
                        Button(l10n.t("transform.reset")) {
                            vm.transform.reset()
                            vm.schedulePreviewRefresh()
                        }
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(SandFlatTheme.accent)
                        .buttonStyle(.plain)
                    }
                }

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 4), spacing: 5) {
                    transformButton(icon: "rotate.left", label: "-90°") {
                        vm.transform.rotateLeft()
                        vm.schedulePreviewRefresh()
                    }
                    transformButton(icon: "rotate.right", label: "+90°") {
                        vm.transform.rotateRight()
                        vm.schedulePreviewRefresh()
                    }
                    transformButton(icon: "arrow.left.and.right.righttriangle.left.righttriangle.right", label: "H", active: vm.transform.flipHorizontal) {
                        vm.transform.flipHorizontal.toggle()
                        vm.schedulePreviewRefresh()
                    }
                    transformButton(icon: "arrow.up.and.down.righttriangle.up.righttriangle.down", label: "V", active: vm.transform.flipVertical) {
                        vm.transform.flipVertical.toggle()
                        vm.schedulePreviewRefresh()
                    }
                }
            }

            // Bouton principal décollé et centré dans la largeur
            Button {
                vm.captureCurrentFrame()
            } label: {
                HStack(spacing: 7) {
                    MonoIcon(name: "camera.aperture", size: 13, weight: .semibold)
                    Text(l10n.t("capture.now"))
                }
            }
            .buttonStyle(FlatMatButtonStyle(kind: .snap, height: 38, horizontalPadding: 20))
            .disabled(vm.activeVideo == nil)
            .padding(.top, 6)
            .frame(maxWidth: .infinity, alignment: .center)
        }
    }

    // MARK: - Onglet Batch

    private var batchTab: some View {
        VStack(spacing: 12) {
            FlatMatCard {
                FlatMatSectionHeader(title: l10n.t("batch.title"))

                HStack {
                    labelText(l10n.t("batch.interval"))
                    Spacer()
                    TextField("", value: $vm.batchIntervalSeconds, format: .number.precision(.fractionLength(0...2)))
                        .textFieldStyle(.plain)
                        .multilineTextAlignment(.trailing)
                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                        .padding(.horizontal, 8)
                        .frame(width: 78, height: 28)
                        .background(SandFlatTheme.inputSurface, in: RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous))
                }

                HStack {
                    labelText(l10n.t("batch.estimate"))
                    Spacer()
                    Text("\(vm.estimatedBatchCount)")
                        .font(.system(size: 12, weight: .bold))
                        .monospacedDigit()
                }

                Toggle(isOn: $vm.batchRunInBackground) {
                    labelText(l10n.t("batch.background"))
                }
                .toggleStyle(FlatMatSwitchStyle())

                ProgressView(value: vm.batchProgress)
                    .tint(SandFlatTheme.accent)
            }

            if vm.isBatchRunning {
                Button {
                    vm.cancelBatch()
                } label: {
                    HStack(spacing: 6) {
                        MonoIcon(name: "xmark.circle", size: 13)
                        Text(l10n.t("batch.cancel"))
                    }
                }
                .buttonStyle(FlatMatButtonStyle(kind: .subtle, height: 38, horizontalPadding: 20))
                .padding(.top, 6)
                .frame(maxWidth: .infinity, alignment: .center)
            } else {
                Button {
                    vm.runBatchExport()
                } label: {
                    HStack(spacing: 7) {
                        MonoIcon(name: "square.stack.3d.up", size: 13, weight: .semibold)
                        Text(l10n.t("batch.run"))
                    }
                }
                .buttonStyle(FlatMatButtonStyle(kind: .primary, height: 38, horizontalPadding: 22))
                .disabled(vm.activeVideo == nil)
                .padding(.top, 6)
                .frame(maxWidth: .infinity, alignment: .center)
            }
        }
    }

    // MARK: - Onglet GIF / MP4

    private var gifTab: some View {
        VStack(spacing: 12) {
            FlatMatCard {
                FlatMatSectionHeader(title: l10n.t("anim.title"))

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 2), spacing: 5) {
                    pillButton(title: l10n.t("anim.gif"), selected: vm.animKind == .gif) {
                        vm.animKind = .gif
                    }
                    pillButton(title: l10n.t("anim.mp4"), selected: vm.animKind == .mp4) {
                        vm.animKind = .mp4
                    }
                }

                HStack {
                    labelText("FPS")
                    Spacer()
                    Text("\(Int(vm.animFPS)) fps")
                        .font(.system(size: 11.5, weight: .bold))
                        .monospacedDigit()
                }
                Slider(value: $vm.animFPS, in: 5...30, step: 1)
                    .tint(SandFlatTheme.accent)

                if vm.animKind == .gif {
                    Toggle(isOn: $vm.animLoopForever) {
                        labelText(l10n.t("anim.loop"))
                    }
                    .toggleStyle(FlatMatSwitchStyle())
                }

                if vm.isAnimRunning {
                    ProgressView(value: vm.animProgress)
                        .tint(SandFlatTheme.accent)
                }
            }

            Button {
                vm.generateAnimation()
            } label: {
                HStack(spacing: 7) {
                    MonoIcon(name: "film", size: 13, weight: .semibold)
                    Text(l10n.t("anim.generate"))
                }
            }
            .buttonStyle(FlatMatButtonStyle(kind: .primary, height: 38, horizontalPadding: 22))
            .disabled(vm.activeVideo == nil || vm.isAnimRunning)
            .padding(.top, 6)
            .frame(maxWidth: .infinity, alignment: .center)
        }
    }

    // MARK: - Onglet EXIF / GPS

    private var exifTab: some View {
        FlatMatCard {
            FlatMatSectionHeader(title: l10n.t("meta.title"))

            Toggle(isOn: $vm.includeDateExif) {
                labelText(l10n.t("meta.exif"))
            }
            .toggleStyle(FlatMatSwitchStyle())

            Toggle(isOn: $vm.includeGPS) {
                labelText(l10n.t("meta.gps"))
            }
            .toggleStyle(FlatMatSwitchStyle())

            VStack(spacing: 5) {
                kvRow(l10n.t("meta.date"), value: vm.metadata.exifDateString(atOffsetSeconds: vm.currentTime))
                kvRow(l10n.t("meta.lat"), value: vm.metadata.formattedLatitude ?? l10n.t("meta.none"))
                kvRow(l10n.t("meta.lon"), value: vm.metadata.formattedLongitude ?? l10n.t("meta.none"))
                kvRow(l10n.t("meta.iptc"), value: vm.metadata.iptcDateString(atOffsetSeconds: vm.currentTime))
            }
        }
    }

    // MARK: - Helpers UI

    private func tabTitle(_ tab: InspectorTab) -> String {
        switch tab {
        case .capture: return l10n.t("tab.capture")
        case .batch: return l10n.t("tab.batch")
        case .gif: return l10n.t("tab.gif")
        case .exif: return l10n.t("tab.exif")
        }
    }

    private func labelText(_ str: String) -> some View {
        Text(str)
            .font(.system(size: 11.5, weight: .medium))
            .foregroundStyle(SandFlatTheme.textSecondary)
            .lineLimit(1)
            .truncationMode(.tail)
    }

    private func pillButton(title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11.5, weight: .semibold))
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .frame(height: 27)
                .foregroundStyle(selected ? SandFlatTheme.onAccentAction : SandFlatTheme.textPrimary)
                .background(
                    selected ? SandFlatTheme.accentAction : SandFlatTheme.subSurface,
                    in: RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous)
                )
        }
        .buttonStyle(.plain)
    }

    private func uhdScalePill(_ scale: UltraHDScale, title: String) -> some View {
        let selected = vm.uhdScale == scale
        return Button {
            vm.uhdScale = scale
        } label: {
            Text(title)
                .font(.system(size: 11.5, weight: .semibold))
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .frame(height: 27)
                .foregroundStyle(selected ? SandFlatTheme.uhdOnAccent : SandFlatTheme.uhdPillFg)
                .background(
                    selected ? SandFlatTheme.uhdAccent : SandFlatTheme.uhdPillBg,
                    in: RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous)
                )
        }
        .buttonStyle(.plain)
    }

    private func transformButton(icon: String, label: String, active: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 3) {
                MonoIcon(name: icon, size: 10.5, weight: .semibold)
                Text(label)
                    .font(.system(size: 11, weight: .semibold))
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity)
            .frame(height: 27)
            .foregroundStyle(active ? SandFlatTheme.onAccentAction : SandFlatTheme.textPrimary)
            .background(
                active ? SandFlatTheme.accentAction : SandFlatTheme.subSurface,
                in: RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous)
            )
        }
        .buttonStyle(.plain)
    }

    private func kvRow(_ key: String, value: String) -> some View {
        HStack {
            Text(key)
                .font(.system(size: 11))
                .foregroundStyle(SandFlatTheme.textSecondary)
                .lineLimit(1)
            Spacer(minLength: 6)
            Text(value)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(SandFlatTheme.textPrimary)
                .lineLimit(1)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(SandFlatTheme.sidebarSurface, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
    }
}
