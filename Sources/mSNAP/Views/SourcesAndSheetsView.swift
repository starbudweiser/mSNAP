import SwiftUI

struct SourcesSidebarView: View {
    @Bindable var vm: SnapViewModel
    var l10n = L10nStore.shared

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                FlatMatSectionHeader(title: l10n.t("sources.title"))
                Spacer()
                Text("\(filteredSources.count)")
                    .font(.system(size: 10.5, weight: .bold))
                    .monospacedDigit()
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .foregroundStyle(SandFlatTheme.textSecondary)
                    .background(SandFlatTheme.subSurface, in: RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous))
            }

            HStack(spacing: 3) {
                sourceTabButton(.finder, title: l10n.t("sources.finder"))
                sourceTabButton(.photos, title: l10n.t("sources.photos"))
                sourceTabButton(.http, title: l10n.t("sources.http"))
            }
            .padding(3)
            .background(SandFlatTheme.subSurface, in: RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous))

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 6) {
                    ForEach(filteredSources) { item in
                        let selected = vm.activeVideo?.id == item.id
                        Button {
                            vm.selectSource(item)
                        } label: {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.title)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(SandFlatTheme.textPrimary)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                HStack {
                                    Text("\(item.resolutionLabel) · \(item.fpsLabel)")
                                    Spacer()
                                    Text(item.durationLabel)
                                }
                                .font(.system(size: 10.5))
                                .monospacedDigit()
                                .foregroundStyle(SandFlatTheme.textSecondary)
                            }
                            .padding(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                selected ? SandFlatTheme.rowSelected : SandFlatTheme.panelSurface,
                                in: RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Spacer(minLength: 4)

            Button {
                switch vm.sourceTab {
                case .finder: vm.openFilePicker()
                case .photos: vm.openPhotosSheet()
                case .http: vm.showHTTPModal = true
                }
            } label: {
                VStack(spacing: 4) {
                    MonoIcon(name: "arrow.down.doc", size: 16)
                        .foregroundStyle(SandFlatTheme.accent)
                    Text(l10n.t("drop.title"))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(SandFlatTheme.textPrimary)
                    Text(l10n.t("drop.sub"))
                        .font(.system(size: 10.5))
                        .foregroundStyle(SandFlatTheme.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(12)
                .frame(maxWidth: .infinity)
                .background(SandFlatTheme.panelSurface, in: RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous)
                        .strokeBorder(SandFlatTheme.borderStrong, style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
                )
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .frame(width: 232)
        .frame(maxHeight: .infinity)
        .background(SandFlatTheme.sidebarSurface)
    }

    private var filteredSources: [VideoItem] {
        vm.sources.filter { $0.sourceKind == vm.sourceTab }
    }

    private func sourceTabButton(_ kind: VideoSourceKind, title: String) -> some View {
        let selected = vm.sourceTab == kind
        return Button {
            vm.sourceTab = kind
        } label: {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .frame(height: 25)
                .foregroundStyle(selected ? SandFlatTheme.textPrimary : SandFlatTheme.textSecondary)
                .background(
                    selected ? SandFlatTheme.panelSurface : Color.clear,
                    in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                )
        }
        .buttonStyle(.plain)
    }
}

struct HTTPUrlSheet: View {
    @Bindable var vm: SnapViewModel
    var l10n = L10nStore.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                MonoIcon(name: "globe", size: 15, weight: .semibold)
                    .foregroundStyle(SandFlatTheme.accent)
                Text(l10n.t("http.title"))
                    .font(.system(size: 14, weight: .bold))
            }

            TextField(l10n.t("http.placeholder"), text: $vm.httpURLInput)
                .textFieldStyle(.plain)
                .font(.system(size: 12.5))
                .padding(.horizontal, 10)
                .frame(height: 34)
                .background(SandFlatTheme.inputSurface, in: RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous))
                .onSubmit { vm.openHTTPURL() }

            HStack {
                Spacer()
                Button(l10n.t("cancel")) { vm.showHTTPModal = false }
                    .buttonStyle(FlatMatButtonStyle(kind: .subtle))
                Button(l10n.t("http.open")) { vm.openHTTPURL() }
                    .buttonStyle(FlatMatButtonStyle(kind: .primary))
            }
        }
        .padding(18)
        .frame(width: 420)
        .background(SandFlatTheme.windowBackground)
    }
}

struct PhotosPickerSheet: View {
    @Bindable var vm: SnapViewModel
    var l10n = L10nStore.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 8) {
                    MonoIcon(name: "photo.on.rectangle", size: 15, weight: .semibold)
                        .foregroundStyle(SandFlatTheme.accent)
                    Text(l10n.t("photos.title"))
                        .font(.system(size: 14, weight: .bold))
                }
                Spacer()
                Button(l10n.t("cancel")) { vm.showPhotosModal = false }
                    .buttonStyle(FlatMatButtonStyle(kind: .subtle, height: 28))
            }

            if vm.photosLoading {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text(l10n.t("photos.loading"))
                        .font(.system(size: 12))
                        .foregroundStyle(SandFlatTheme.textSecondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if vm.photosDenied {
                Text(l10n.t("photos.denied"))
                    .font(.system(size: 12.5))
                    .foregroundStyle(SandFlatTheme.danger)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if vm.photosVideos.isEmpty {
                Text(l10n.t("photos.empty"))
                    .font(.system(size: 12.5))
                    .foregroundStyle(SandFlatTheme.textSecondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(vm.photosVideos) { entry in
                    HStack {
                        MonoIcon(name: "video.fill", size: 13)
                            .foregroundStyle(SandFlatTheme.accent)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.title)
                                .font(.system(size: 12.5, weight: .semibold))
                                .lineLimit(1)
                            Text("\(entry.width)×\(entry.height) · \(TimecodeFormatter.short(entry.duration))")
                                .font(.system(size: 11))
                                .monospacedDigit()
                                .foregroundStyle(SandFlatTheme.textSecondary)
                        }
                        Spacer()
                        Button(l10n.t("photos.open")) {
                            vm.selectPhotosEntry(entry)
                        }
                        .buttonStyle(FlatMatButtonStyle(kind: .primary, height: 26, horizontalPadding: 10))
                    }
                    .padding(.vertical, 3)
                }
                .listStyle(.plain)
                .clipShape(RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous))
            }
        }
        .padding(18)
        .frame(width: 480, height: 380)
        .background(SandFlatTheme.windowBackground)
    }
}
