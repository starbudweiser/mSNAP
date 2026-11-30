import SwiftUI
import UniformTypeIdentifiers

struct MainView: View {
    @Bindable var vm: SnapViewModel
    var l10n = L10nStore.shared

    var body: some View {
        VStack(spacing: 0) {
            topbar
            Divider().overlay(SandFlatTheme.border)

            HStack(spacing: 0) {
                if vm.layout == .workbench {
                    SourcesSidebarView(vm: vm)
                    Divider().overlay(SandFlatTheme.border)
                }

                VStack(spacing: 10) {
                    PlayerStageView(vm: vm)
                    TransportTimelineView(vm: vm)
                }
                .padding(12)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(SandFlatTheme.windowBackground)

                if vm.layout != .cinema || vm.isCinemaDrawerOpen {
                    Divider().overlay(SandFlatTheme.border)
                    InspectorView(vm: vm)
                }
            }
        }
        .background(SandFlatTheme.windowBackground)
        .overlay(alignment: .bottomTrailing) {
            if let msg = vm.toastMessage {
                HStack(spacing: 7) {
                    MonoIcon(name: "checkmark.circle.fill", size: 13)
                        .foregroundStyle(SandFlatTheme.accent)
                    Text(msg)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(SandFlatTheme.textPrimary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(SandFlatTheme.panelSurface, in: RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous))
                .shadow(color: Color.black.opacity(0.18), radius: 12, y: 4)
                .padding(16)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .onDrop(of: [.fileURL], isTargeted: nil) { providers in
            handleDrop(providers: providers)
        }
        .sheet(isPresented: $vm.showHTTPModal) {
            HTTPUrlSheet(vm: vm)
        }
        .sheet(isPresented: $vm.showPhotosModal) {
            PhotosPickerSheet(vm: vm)
        }
    }

    private var topbar: some View {
        HStack(spacing: 10) {
            // Décalage pour les feux tricolores macOS (x=16, 36, 56 + 14pt = 70pt)
            Color.clear.frame(width: 72, height: 1)

            BrandWordmark(size: 15)

            if let video = vm.activeVideo {
                HStack(spacing: 5) {
                    badgePill("\(video.codec) · \(video.fpsLabel)")
                    if !vm.transform.isIdentity {
                        badgePill("\(vm.transform.degrees)°", accent: true)
                    }
                }
            }

            HStack(spacing: 5) {
                Button {
                    vm.openFilePicker()
                } label: {
                    HStack(spacing: 5) {
                        MonoIcon(name: "folder", size: 12)
                        Text(l10n.t("open.file"))
                    }
                }
                .buttonStyle(FlatMatButtonStyle(kind: .subtle, height: 28))

                Button {
                    vm.openPhotosSheet()
                } label: {
                    HStack(spacing: 5) {
                        MonoIcon(name: "photo.on.rectangle", size: 12)
                        Text(l10n.t("open.photos"))
                    }
                }
                .buttonStyle(FlatMatButtonStyle(kind: .subtle, height: 28))

                Button {
                    vm.showHTTPModal = true
                } label: {
                    HStack(spacing: 5) {
                        MonoIcon(name: "globe", size: 12)
                        Text(l10n.t("open.http"))
                    }
                }
                .buttonStyle(FlatMatButtonStyle(kind: .subtle, height: 28))
            }

            Spacer(minLength: 8)

            // Sélecteur des 3 dispositions (Épuré par défaut)
            HStack(spacing: 2) {
                layoutPill(.studio, icon: "rectangle.split.2x1", title: l10n.t("layout.studio"))
                layoutPill(.workbench, icon: "rectangle.split.3x1", title: l10n.t("layout.workbench"))
                layoutPill(.cinema, icon: "rectangle.inset.filled", title: l10n.t("layout.cinema"))
            }
            .padding(2)
            .background(SandFlatTheme.subSurface, in: RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous))

            // Sélecteur thème (Auto / Sable / Sombre)
            Menu {
                ForEach(AppAppearance.allCases) { mode in
                    Button {
                        vm.appearance = mode
                    } label: {
                        HStack {
                            Text(l10n.t("theme.\(mode.rawValue)"))
                            if vm.appearance == mode {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    MonoIcon(name: vm.appearance == .dark ? "moon.fill" : (vm.appearance == .light ? "sun.max.fill" : "circle.lefthalf.filled"), size: 11.5)
                    Text(l10n.t("theme.\(vm.appearance.rawValue)"))
                        .font(.system(size: 11.5, weight: .medium))
                }
                .padding(.horizontal, 9)
                .frame(height: 28)
                .foregroundStyle(SandFlatTheme.textPrimary)
                .background(SandFlatTheme.subSurface, in: RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous))
            }
            .menuStyle(.borderlessButton)
            .fixedSize()

            // Sélecteur langue (FR / EN / IT / ES)
            Menu {
                ForEach(AppLanguage.allCases) { lang in
                    Button {
                        l10n.language = lang
                    } label: {
                        HStack {
                            Text(lang.displayName)
                            if l10n.language == lang {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    MonoIcon(name: "character.bubble", size: 11.5)
                    Text(l10n.language.shortCode)
                        .font(.system(size: 11.5, weight: .semibold))
                }
                .padding(.horizontal, 9)
                .frame(height: 28)
                .foregroundStyle(SandFlatTheme.textPrimary)
                .background(SandFlatTheme.subSurface, in: RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous))
            }
            .menuStyle(.borderlessButton)
            .fixedSize()

            // Grille règle des tiers & tiroir Cinéma
            Button {
                vm.showGrid.toggle()
            } label: {
                MonoIcon(name: "grid", size: 12.5)
            }
            .buttonStyle(FlatMatButtonStyle(kind: vm.showGrid ? .primary : .subtle, height: 28, horizontalPadding: 9))

            if vm.layout == .cinema {
                Button {
                    vm.isCinemaDrawerOpen.toggle()
                } label: {
                    MonoIcon(name: "sidebar.right", size: 12.5)
                }
                .buttonStyle(FlatMatButtonStyle(kind: vm.isCinemaDrawerOpen ? .primary : .subtle, height: 28, horizontalPadding: 9))
            }

            Button {
                vm.captureCurrentFrame()
            } label: {
                HStack(spacing: 6) {
                    MonoIcon(name: "camera.aperture", size: 12, weight: .semibold)
                    Text(l10n.t("capture.now").replacingOccurrences(of: " (⌘S)", with: ""))
                }
            }
            .buttonStyle(FlatMatButtonStyle(kind: .snap, height: 30, horizontalPadding: 12))
            .disabled(vm.activeVideo == nil)
        }
        .padding(.trailing, 14)
        .frame(height: 48)
        .background(SandFlatTheme.windowBackground)
    }

    private func layoutPill(_ mode: WorkspaceLayout, icon: String, title: String) -> some View {
        let selected = vm.layout == mode
        return Button {
            vm.layout = mode
        } label: {
            HStack(spacing: 4) {
                MonoIcon(name: icon, size: 11)
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
            }
            .lineLimit(1)
            .padding(.horizontal, 8)
            .frame(height: 24)
            .foregroundStyle(selected ? SandFlatTheme.textPrimary : SandFlatTheme.textSecondary)
            .background(
                selected ? SandFlatTheme.panelSurface : Color.clear,
                in: RoundedRectangle(cornerRadius: 6, style: .continuous)
            )
        }
        .buttonStyle(.plain)
    }

    private func badgePill(_ text: String, accent: Bool = false) -> some View {
        Text(text)
            .font(.system(size: 10.5, weight: .semibold))
            .monospacedDigit()
            .lineLimit(1)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .foregroundStyle(accent ? SandFlatTheme.accent : SandFlatTheme.textSecondary)
            .background(
                accent ? SandFlatTheme.accentSoft : SandFlatTheme.subSurface,
                in: RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous)
            )
    }

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        var matched = false
        for p in providers where p.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            matched = true
            _ = p.loadObject(ofClass: URL.self) { url, _ in
                if let url {
                    Task { @MainActor in
                        vm.handleDroppedURLs([url])
                    }
                }
            }
        }
        return matched
    }
}
