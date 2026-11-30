// mSNAP — mise à jour depuis les releases GitHub : recherche quotidienne, vérification de la signature, remplacement et relance.
import AppKit
import Observation

enum VersionCompare {
    static func parts(_ v: String) -> [Int] {
        v.trimmingCharacters(in: CharacterSet(charactersIn: "vV "))
            .split(separator: ".")
            .map { Int($0.filter(\.isNumber)) ?? 0 }
    }

    static func isNewer(_ a: String, than b: String) -> Bool {
        let x = parts(a), y = parts(b)
        for i in 0..<max(x.count, y.count) {
            let p = i < x.count ? x[i] : 0, q = i < y.count ? y[i] : 0
            if p != q { return p > q }
        }
        return false
    }
}

enum UpdateError: LocalizedError {
    case noRelease, download, badSignature, badVersion

    var errorDescription: String? {
        switch self {
        case .noRelease: return L10nTable.current("upd.err.none")
        case .download: return L10nTable.current("upd.err.download")
        case .badSignature: return L10nTable.current("upd.err.signature")
        case .badVersion: return L10nTable.current("upd.err.version")
        }
    }
}

@MainActor
@Observable
final class Updater {
    static let shared = Updater()

    enum State: Equatable {
        case idle, checking, upToDate
        case available(String)
        case downloading
        case failed(String)
    }

    static let repo = "starbudweiser/mSNAP"
    static let teamID = "35KLMK53PN"          // seule signature acceptée pour une mise à jour
    private static let interval: TimeInterval = 24 * 3600

    private(set) var state: State = .idle
    var autoUpdate: Bool = UserDefaults.standard.object(forKey: "autoUpdate") as? Bool ?? true {
        didSet { UserDefaults.standard.set(autoUpdate, forKey: "autoUpdate") }
    }

    /// Traitement en cours : jamais d'installation.
    @ObservationIgnored var isBusy: () -> Bool = { false }
    /// Travail ouvert (vidéo chargée) : pas d'installation automatique, qui relancerait l'appli.
    @ObservationIgnored var hasOpenWork: () -> Bool = { false }
    @ObservationIgnored var onAvailable: (String) -> Void = { _ in }
    @ObservationIgnored private var assetURL: URL?

    /// L'édition de développement ne se met jamais à jour.
    let isDev = Bundle.main.bundleIdentifier?.hasSuffix(".dev") ?? true
    var currentVersion: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0" }

    func start() {
        guard !isDev else { return }
        Timer.scheduledTimer(withTimeInterval: 600, repeats: true) { _ in
            MainActor.assumeIsolated { Updater.shared.tick() }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { Updater.shared.tick() }
    }

    /// Une recherche par jour ; installation automatique seulement si rien n'est ouvert ni en cours.
    func tick() {
        let last = UserDefaults.standard.object(forKey: "updateLastCheck") as? Date ?? .distantPast
        if case .available = state {
            installIfIdle()
        } else if autoUpdate, state != .checking, state != .downloading, Date().timeIntervalSince(last) > Self.interval {
            Task { await check(); installIfIdle() }
        }
    }

    private func installIfIdle() {
        guard autoUpdate, !isBusy(), !hasOpenWork(), NSApp.modalWindow == nil, case .available = state else { return }
        Task { await install() }
    }

    func check() async {
        guard !isDev, state != .checking, state != .downloading else { return }
        state = .checking
        do {
            var req = URLRequest(url: URL(string: "https://api.github.com/repos/\(Self.repo)/releases/latest")!)
            req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            req.timeoutInterval = 20
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard (resp as? HTTPURLResponse)?.statusCode == 200,
                  let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let tag = json["tag_name"] as? String else { throw UpdateError.noRelease }
            UserDefaults.standard.set(Date(), forKey: "updateLastCheck")
            guard VersionCompare.isNewer(tag, than: currentVersion) else { state = .upToDate; return }
            let assets = json["assets"] as? [[String: Any]] ?? []
            let zip = assets.first { ($0["name"] as? String)?.hasSuffix(".zip") == true }
            guard let s = zip?["browser_download_url"] as? String, let url = URL(string: s),
                  url.scheme == "https" else { throw UpdateError.noRelease }
            assetURL = url
            let version = tag.trimmingCharacters(in: CharacterSet(charactersIn: "vV"))
            state = .available(version)
            if !autoUpdate { onAvailable(version) }
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    /// Télécharge la nouvelle version, vérifie sa signature, puis remplace l'appli et la relance.
    func install() async {
        guard case .available(let version) = state, let url = assetURL, !isBusy() else { return }
        state = .downloading
        do {
            let work = FileManager.default.temporaryDirectory.appendingPathComponent("mSNAP-update-\(UUID().uuidString)")
            try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
            let (tmp, resp) = try await URLSession.shared.download(from: url)
            guard (resp as? HTTPURLResponse)?.statusCode == 200 else { throw UpdateError.download }
            let zip = work.appendingPathComponent("update.zip")
            try FileManager.default.moveItem(at: tmp, to: zip)
            let out = work.appendingPathComponent("out")
            try await Self.run("/usr/bin/ditto", ["-x", "-k", zip.path, out.path])
            let app = out.appendingPathComponent("mSNAP.app")
            try await verify(app)
            // Un traitement a pu démarrer pendant le téléchargement.
            guard !isBusy(), NSApp.modalWindow == nil else { state = .available(version); return }
            try swapAndRelaunch(new: app, work: work)
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    /// La nouvelle appli doit être valide, signée par la même équipe, du même identifiant et plus récente.
    private func verify(_ app: URL) async throws {
        try await Self.run("/usr/bin/codesign", ["--verify", "--deep", "--strict", app.path])
        let requirement = "=anchor apple generic and certificate leaf[subject.OU] = \"\(Self.teamID)\""
        try await Self.run("/usr/bin/codesign", ["--verify", "-R", requirement, app.path])
        guard let plist = NSDictionary(contentsOf: app.appendingPathComponent("Contents/Info.plist")),
              plist["CFBundleIdentifier"] as? String == Bundle.main.bundleIdentifier,
              let v = plist["CFBundleShortVersionString"] as? String,
              VersionCompare.isNewer(v, than: currentVersion) else { throw UpdateError.badVersion }
    }

    nonisolated static func quoted(_ s: String) -> String { "'" + s.replacingOccurrences(of: "'", with: "'\\''") + "'" }

    /// Script détaché : attend la fin de l'appli, garde l'ancienne copie (remise en cas d'échec), remplace puis relance.
    nonisolated static func installScript(pid: Int32, newApp: String, destination: String, work: String, quiet: Bool = false) -> String {
        let old = destination + ".old"
        // En arrière-plan, la nouvelle version se relance sans prendre le focus.
        let reopen = quiet ? " --args --silent" : ""
        return """
        #!/bin/sh
        while kill -0 \(pid) 2>/dev/null; do sleep 0.2; done
        rm -rf \(quoted(old))
        mv \(quoted(destination)) \(quoted(old)) || exit 1
        if /usr/bin/ditto \(quoted(newApp)) \(quoted(destination)); then
            rm -rf \(quoted(old))
        else
            rm -rf \(quoted(destination)); mv \(quoted(old)) \(quoted(destination))
        fi
        /usr/bin/open \(quiet ? "-g " : "")\(quoted(destination))\(reopen)
        rm -rf \(quoted(work))
        """
    }

    private func swapAndRelaunch(new: URL, work: URL) throws {
        let script = work.appendingPathComponent("swap.sh")
        try Self.installScript(pid: ProcessInfo.processInfo.processIdentifier, newApp: new.path,
                               destination: Bundle.main.bundlePath, work: work.path, quiet: !NSApp.isActive)
            .write(to: script, atomically: true, encoding: .utf8)
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/sh")
        p.arguments = [script.path]
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        try p.run()
        NSApp.terminate(nil)
    }

    private nonisolated static func run(_ exe: String, _ args: [String]) async throws {
        let ok: Bool = await withCheckedContinuation { cont in
            DispatchQueue.global().async {
                let p = Process()
                p.executableURL = URL(fileURLWithPath: exe)
                p.arguments = args
                p.standardOutput = FileHandle.nullDevice
                p.standardError = FileHandle.nullDevice
                do { try p.run() } catch { cont.resume(returning: false); return }
                p.waitUntilExit()
                cont.resume(returning: p.terminationStatus == 0)
            }
        }
        if !ok { throw exe.hasSuffix("codesign") ? UpdateError.badSignature : UpdateError.download }
    }
}
