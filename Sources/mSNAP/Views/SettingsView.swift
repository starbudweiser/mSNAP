import AppKit
import SwiftUI

/// Réglages : mises à jour (une carte seule, centrée, aux couleurs de l'appli).
struct SettingsView: View {
    @Bindable var vm: SnapViewModel
    @Bindable var updater = Updater.shared
    var l10n = L10nStore.shared

    var body: some View {
        FlatMatCard(padding: 24, spacing: 12) {
            FlatMatSectionHeader(title: l10n.t("upd.title"))

            Toggle(isOn: $updater.autoUpdate) {
                text(l10n.t("upd.auto"), color: SandFlatTheme.textPrimary)
            }
            .toggleStyle(FlatMatSwitchStyle())
            .disabled(updater.isDev)

            text(l10n.t("upd.auto.hint"), color: SandFlatTheme.textSecondary, size: 11.5)

            VStack(spacing: 10) {
                text(status, color: SandFlatTheme.textPrimary)
                if case .available = updater.state, vm.isBusy {
                    text(l10n.t("upd.busy"), color: SandFlatTheme.textSecondary, size: 11.5)
                }
                Button(l10n.t("upd.check")) { Task { await updater.check() } }
                    .buttonStyle(FlatMatButtonStyle(kind: .subtle))
                    .disabled(updater.isDev || updater.state == .checking || updater.state == .downloading)
                if case .available(let version) = updater.state {
                    Button(l10n.tf("upd.install", version)) { Task { await updater.install() } }
                        .buttonStyle(FlatMatButtonStyle(kind: .primary))
                        .disabled(vm.isBusy)
                }
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.top, 6)
        }
        .padding(20)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
        .background(SandFlatTheme.windowBackground)
    }

    private func text(_ string: String, color: Color, size: CGFloat = 13) -> some View {
        Text(string)
            .font(.system(size: size))
            .foregroundStyle(color)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var status: String {
        if updater.isDev { return l10n.t("upd.dev") }
        switch updater.state {
        case .idle: return l10n.tf("upd.version", updater.currentVersion)
        case .checking: return l10n.t("upd.checking")
        case .upToDate: return l10n.tf("upd.uptodate", updater.currentVersion)
        case .available(let v): return l10n.tf("upd.available", v)
        case .downloading: return l10n.t("upd.downloading")
        case .failed(let e): return l10n.tf("upd.failed", e)
        }
    }
}

@MainActor
enum SettingsWindow {
    private static var window: NSWindow?

    static func show(vm: SnapViewModel, over host: NSWindow?) {
        if window == nil {
            let controller = NSHostingController(rootView: SettingsView(vm: vm))
            controller.sizingOptions = [.preferredContentSize]
            let w = NSWindow(contentViewController: controller)
            w.styleMask = [.titled, .closable]
            w.isReleasedWhenClosed = false
            w.backgroundColor = SandFlatTheme.bgNS
            w.titlebarAppearsTransparent = true
            window = w
        }
        guard let w = window else { return }
        w.title = L10nStore.shared.t("settings.title")
        w.layoutIfNeeded()
        if !w.isVisible {
            if let host, host.isVisible {
                w.setFrameOrigin(NSPoint(x: host.frame.midX - w.frame.width / 2, y: host.frame.midY - w.frame.height / 2))
            } else {
                w.center()
            }
        }
        w.makeKeyAndOrderFront(nil)
    }

    static func retitle() { window?.title = L10nStore.shared.t("settings.title") }
}
