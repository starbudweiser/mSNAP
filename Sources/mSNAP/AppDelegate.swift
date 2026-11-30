import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuItemValidation {
    let vm = SnapViewModel()
    private var mainWindow: NSWindow?
    /// `--silent` (essais) : la fenêtre s'ouvre derrière les autres, sans prendre le focus.
    private let silent = CommandLine.arguments.contains("--silent")
    private static let sizeKey = "mSNAP.mainWindowSize"
    private static let barHeight: CGFloat = 48

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        vm.appearance.apply()
        buildMenu()
        showMainWindow()
        NotificationCenter.default.addObserver(forName: .msnapLanguageChanged, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in
                self?.buildMenu()
                About.invalidate()
                SettingsWindow.retitle()
            }
        }
        let updater = Updater.shared
        updater.isBusy = { [weak self] in self?.vm.isBusy ?? false }
        updater.hasOpenWork = { [weak self] in self?.vm.activeVideo != nil }
        updater.onAvailable = { [weak self] in self?.vm.showToast(L10nStore.shared.tf("upd.available", $0)) }
        updater.start()
    }

    func showMainWindow() {
        if mainWindow == nil {
            let defaultSize = NSSize(width: 1240, height: 780)
            let minSize = NSSize(width: 1080, height: 680)

            let w = NSWindow(
                contentRect: NSRect(origin: .zero, size: defaultSize),
                styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                backing: .buffered,
                defer: false
            )
            w.titlebarAppearsTransparent = true
            w.titleVisibility = .hidden
            w.isReleasedWhenClosed = false
            w.title = "mSNAP"
            w.backgroundColor = SandFlatTheme.bgNS
            w.minSize = minSize
            w.isMovableByWindowBackground = true

            w.contentView = NSHostingView(rootView: MainView(vm: vm).ignoresSafeArea())

            let saved = NSSizeFromString(UserDefaults.standard.string(forKey: Self.sizeKey) ?? "")
            var size = (saved.width >= minSize.width && saved.height >= minSize.height) ? saved : defaultSize

            if let zone = (NSScreen.screens.first { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) } ?? NSScreen.main)?.visibleFrame {
                size = NSSize(width: min(size.width, zone.width), height: min(size.height, zone.height))
                w.setFrame(
                    NSRect(
                        x: (zone.midX - size.width / 2).rounded(),
                        y: (zone.midY - size.height / 2).rounded(),
                        width: size.width,
                        height: size.height
                    ),
                    display: false
                )
            } else {
                w.setContentSize(size)
                w.center()
            }

            NotificationCenter.default.addObserver(forName: NSWindow.didEndLiveResizeNotification, object: w, queue: .main) { [weak w] _ in
                Task { @MainActor in
                    guard let win = w, !win.styleMask.contains(.fullScreen) else { return }
                    UserDefaults.standard.set(NSStringFromSize(win.frame.size), forKey: Self.sizeKey)
                }
            }
            for n in [
                NSWindow.didResizeNotification,
                NSWindow.didEndLiveResizeNotification,
                NSWindow.didExitFullScreenNotification,
                NSWindow.didEnterFullScreenNotification
            ] {
                NotificationCenter.default.addObserver(forName: n, object: w, queue: .main) { [weak self] _ in
                    Task { @MainActor in
                        self?.layoutTrafficLights()
                    }
                }
            }

            mainWindow = w
        }

        if silent {
            mainWindow?.orderBack(nil)
        } else {
            mainWindow?.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
        layoutTrafficLights()
        DispatchQueue.main.async { self.layoutTrafficLights() }
    }

    /// Boutons de fenêtre centrés verticalement dans notre barre supérieure de 48 pt.
    func layoutTrafficLights() {
        guard let w = mainWindow,
              let close = w.standardWindowButton(.closeButton),
              let mini = w.standardWindowButton(.miniaturizeButton),
              let zoom = w.standardWindowButton(.zoomButton),
              let container = close.superview?.superview,
              !w.styleMask.contains(.fullScreen) else { return }
        let h = Self.barHeight
        var f = container.frame
        f.size.height = h
        f.origin.y = w.frame.height - h
        container.frame = f
        for (i, b) in [close, mini, zoom].enumerated() {
            var bf = b.frame
            bf.origin.x = 16 + CGFloat(i) * 20
            bf.origin.y = (h - bf.height) / 2
            b.frame = bf
        }
    }

    func buildMenu() {
        let mainMenu = NSMenu()
        let l10n = L10nStore.shared

        @discardableResult
        func add(_ menu: NSMenu, _ title: String, _ action: Selector?, _ key: String = "",
                 mods: NSEvent.ModifierFlags = .command, target: AnyObject? = nil) -> NSMenuItem {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
            item.keyEquivalentModifierMask = mods
            item.target = target
            menu.addItem(item)
            return item
        }
        func submenu(_ title: String) -> NSMenu {
            let item = NSMenuItem()
            let menu = NSMenu(title: title)
            item.submenu = menu
            mainMenu.addItem(item)
            return menu
        }

        let app = submenu("mSNAP")
        add(app, l10n.t("menu.settings"), #selector(menuSettings), ",", target: self)
        add(app, l10n.t("menu.checkUpdates"), #selector(menuCheckUpdates), target: self)
        app.addItem(.separator())
        add(app, l10n.t("menu.hide"), #selector(NSApplication.hide(_:)), "h")
        add(app, l10n.t("menu.hideOthers"), #selector(NSApplication.hideOtherApplications(_:)), "h", mods: [.command, .option])
        add(app, l10n.t("menu.showAll"), #selector(NSApplication.unhideAllApplications(_:)))
        app.addItem(.separator())
        // « À propos » juste au-dessus de « Quitter » (règle Socle)
        add(app, l10n.t("menu.about"), #selector(menuAbout), target: self)
        add(app, l10n.t("menu.quit"), #selector(NSApplication.terminate(_:)), "q")

        let file = submenu(l10n.t("menu.file"))
        add(file, l10n.t("open.file"), #selector(menuOpenFile), "o", target: self)
        add(file, l10n.t("capture.top"), #selector(menuCapture), "s", target: self)
        file.addItem(.separator())
        add(file, l10n.t("menu.close"), #selector(NSWindow.performClose(_:)), "w")

        let edit = submenu(l10n.t("menu.edit"))
        add(edit, l10n.t("menu.undo"), Selector(("undo:")), "z")
        add(edit, l10n.t("menu.redo"), Selector(("redo:")), "z", mods: [.command, .shift])
        edit.addItem(.separator())
        add(edit, l10n.t("menu.cut"), #selector(NSText.cut(_:)), "x")
        add(edit, l10n.t("menu.copy"), #selector(NSText.copy(_:)), "c")
        add(edit, l10n.t("menu.paste"), #selector(NSText.paste(_:)), "v")
        add(edit, l10n.t("menu.selectAll"), #selector(NSText.selectAll(_:)), "a")

        let playback = submenu(l10n.t("menu.playback"))
        add(playback, "\(l10n.t("play")) / \(l10n.t("pause"))", #selector(menuTogglePlay), " ", mods: [], target: self)
        add(playback, "-1f", #selector(menuPrevFrame), String(UnicodeScalar(NSLeftArrowFunctionKey)!), mods: [], target: self)
        add(playback, "+1f", #selector(menuNextFrame), String(UnicodeScalar(NSRightArrowFunctionKey)!), mods: [], target: self)
        playback.addItem(.separator())
        add(playback, "[ In", #selector(menuMarkIn), "i", mods: [], target: self)
        add(playback, "Out ]", #selector(menuMarkOut), "o", mods: [], target: self)

        let windowMenu = submenu(l10n.t("menu.window"))
        add(windowMenu, l10n.t("menu.minimize"), #selector(NSWindow.performMiniaturize(_:)), "m")
        NSApp.windowsMenu = windowMenu

        NSApp.mainMenu = mainMenu
    }

    /// Les raccourcis sans modificateur (espace, flèches, I, O) laissent la main aux champs de saisie.
    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        let playback = [#selector(menuTogglePlay), #selector(menuPrevFrame), #selector(menuNextFrame),
                        #selector(menuMarkIn), #selector(menuMarkOut)]
        if let action = item.action, playback.contains(action) {
            return !(NSApp.keyWindow?.firstResponder is NSText)
        }
        return true
    }

    @objc private func menuAbout() { About.show() }
    @objc private func menuSettings() { SettingsWindow.show(vm: vm, over: mainWindow) }
    @objc private func menuCheckUpdates() {
        SettingsWindow.show(vm: vm, over: mainWindow)
        Task { await Updater.shared.check() }
    }
    @objc private func menuOpenFile() { vm.openFilePicker() }
    @objc private func menuCapture() { vm.captureCurrentFrame() }
    @objc private func menuTogglePlay() { vm.togglePlay() }
    @objc private func menuPrevFrame() { vm.stepFrames(-1) }
    @objc private func menuNextFrame() { vm.stepFrames(1) }
    @objc private func menuMarkIn() { vm.markIn() }
    @objc private func menuMarkOut() { vm.markOut() }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { showMainWindow() }
        return true
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        showMainWindow()
        vm.handleDroppedURLs(urls)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}
