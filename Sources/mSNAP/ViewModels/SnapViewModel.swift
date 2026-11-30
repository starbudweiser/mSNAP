import AppKit
@preconcurrency import AVFoundation
import Foundation
import Observation
import UniformTypeIdentifiers

@MainActor
@Observable
final class SnapViewModel {
    // Apparence & disposition (Studio Épuré par défaut)
    var layout: WorkspaceLayout = .studio
    var appearance: AppAppearance = .auto {
        didSet {
            UserDefaults.standard.set(appearance.rawValue, forKey: "msnap.appearance")
            appearance.apply()
        }
    }
    var inspectorTab: InspectorTab = .capture
    var sourceTab: VideoSourceKind = .finder
    var isCinemaDrawerOpen: Bool = true

    // Sources & lecteur
    var sources: [VideoItem] = []
    var activeVideo: VideoItem?
    var player: AVPlayer?
    var currentAsset: AVURLAsset?
    var metadata: FrameMetadata = FrameMetadata()
    var filmstrip: [NSImage] = []

    // Temps & plage
    var currentTime: Double = 0
    var duration: Double = 0
    var fps: Double = 30
    var inTime: Double = 0
    var outTime: Double = 0
    var isPlaying: Bool = false

    // Transformations sans réencodage
    var transform: VideoTransform = VideoTransform()
    var showGrid: Bool = false

    // Options d'export
    var exportFormat: ImageExportFormat = .png
    var jpegQuality: Double = 0.95
    var keepNativeResolution: Bool = true
    var copyToClipboard: Bool = false

    // Amélioration Ultra HD (CoreML + restauration photo)
    var uhdEnabled: Bool = true {
        didSet { schedulePreviewRefresh() }
    }
    var uhdScale: UltraHDScale = .uhd2x {
        didSet { schedulePreviewRefresh() }
    }
    var uhdSplitEnabled: Bool = false {
        didSet { schedulePreviewRefresh() }
    }
    var uhdSplitRatio: Double = 0.55 {
        didSet { schedulePreviewRefresh() }
    }
    var splitPreviewImage: NSImage?
    var isRenderingPreview: Bool = false

    // Batch & animation
    var batchIntervalSeconds: Double = 1.0
    var batchRunInBackground: Bool = true
    var isBatchRunning: Bool = false
    var batchProgress: Double = 0
    private(set) var activeCaptures = 0

    /// Vrai pendant un traitement : aucune mise à jour ne s'installe.
    var isBusy: Bool { isBatchRunning || isAnimRunning || activeCaptures > 0 }

    var animKind: AnimationExportKind = .gif
    var animFPS: Double = 15
    var animLoopForever: Bool = true
    var isAnimRunning: Bool = false
    var animProgress: Double = 0

    // Métadonnées
    var includeDateExif: Bool = true
    var includeGPS: Bool = true

    // Captures récentes & modales
    var recentCaptures: [CapturedFrame] = []
    var showHTTPModal: Bool = false
    var httpURLInput: String = ""
    var showPhotosModal: Bool = false
    var photosVideos: [PhotosVideoEntry] = []
    var photosLoading: Bool = false
    var photosDenied: Bool = false

    // Notification
    var toastMessage: String?

    private var timeObserver: Any?
    private var endObserver: NSObjectProtocol?
    private var previewTask: Task<Void, Never>?
    private var batchTask: Task<Void, Never>?
    private var toastTask: Task<Void, Never>?

    init() {
        if let savedApp = UserDefaults.standard.string(forKey: "msnap.appearance"),
           let parsed = AppAppearance(rawValue: savedApp) {
            self.appearance = parsed
        }
    }

    var currentFrameIndex: Int {
        Int((currentTime * max(1, fps)).rounded())
    }

    var estimatedBatchCount: Int {
        guard outTime > inTime else { return 1 }
        return max(1, Int(((outTime - inTime) / max(0.05, batchIntervalSeconds)).rounded()) + 1)
    }

    var isCoreMLReady: Bool {
        UltraHDEnhancer.shared.isCoreMLAvailable
    }

    // MARK: - Chargement de vidéos

    func openFilePicker() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        panel.allowedContentTypes = [.movie, .mpeg4Movie, .quickTimeMovie, .video]
        if panel.runModal() == .OK {
            Task {
                for url in panel.urls {
                    await loadVideo(from: url, kind: .finder)
                }
            }
        }
    }

    func openHTTPURL() {
        let trimmed = httpURLInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https" else {
            showToast(L10nStore.shared.tf("toast.error", L10nStore.shared.t("err.url")))
            return
        }
        showHTTPModal = false
        Task {
            await loadVideo(from: url, kind: .http)
        }
    }

    func openPhotosSheet() {
        showPhotosModal = true
        photosLoading = true
        photosDenied = false
        Task {
            do {
                let items = try await PhotosLibraryService.fetchVideos()
                photosVideos = items
                photosLoading = false
            } catch VideoEngineError.photosAccessDenied {
                photosDenied = true
                photosLoading = false
            } catch {
                photosLoading = false
                showToast(L10nStore.shared.tf("toast.error", error.localizedDescription))
            }
        }
    }

    func selectPhotosEntry(_ entry: PhotosVideoEntry) {
        showPhotosModal = false
        Task {
            do {
                let url = try await PhotosLibraryService.resolveURL(for: entry.id)
                await loadVideo(from: url, kind: .photos, customTitle: entry.title, phId: entry.id)
            } catch {
                showToast(L10nStore.shared.tf("toast.error", error.localizedDescription))
            }
        }
    }

    func handleDroppedURLs(_ urls: [URL]) {
        Task {
            for url in urls {
                await loadVideo(from: url, kind: .finder)
            }
        }
    }

    func loadVideo(from url: URL, kind: VideoSourceKind, customTitle: String? = nil, phId: String? = nil) async {
        do {
            let info = try await VideoEngine.inspect(url: url)
            let item = VideoItem(
                title: customTitle ?? url.lastPathComponent,
                url: url,
                sourceKind: kind,
                width: info.width,
                height: info.height,
                fps: info.fps,
                durationSeconds: info.durationSeconds,
                codec: info.codec,
                phAssetLocalId: phId
            )
            if !sources.contains(where: { $0.url == url }) {
                sources.insert(item, at: 0)
            }
            activateVideo(item, info: info)
        } catch {
            showToast(L10nStore.shared.tf("toast.error", error.localizedDescription))
        }
    }

    func selectSource(_ item: VideoItem) {
        guard let url = item.url else { return }
        Task {
            do {
                let info = try await VideoEngine.inspect(url: url)
                activateVideo(item, info: info)
            } catch {
                showToast(L10nStore.shared.tf("toast.error", error.localizedDescription))
            }
        }
    }

    private func activateVideo(_ item: VideoItem, info: LoadedVideoInfo) {
        cleanupPlayerObservers()
        let asset = AVURLAsset(url: info.url)
        let playerItem = AVPlayerItem(asset: asset)
        let avPlayer = AVPlayer(playerItem: playerItem)

        self.activeVideo = item
        self.currentAsset = asset
        self.player = avPlayer
        self.metadata = info.metadata
        self.fps = info.fps
        self.duration = info.durationSeconds
        self.currentTime = 0
        self.inTime = 0
        self.outTime = info.durationSeconds
        self.isPlaying = false
        self.transform.reset()
        self.splitPreviewImage = nil

        let interval = CMTime(seconds: 1.0 / 30.0, preferredTimescale: 600)
        timeObserver = avPlayer.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            guard let self else { return }
            Task { @MainActor in
                let sec = time.seconds
                if sec.isFinite {
                    self.currentTime = min(self.duration, max(0, sec))
                }
            }
        }
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: playerItem,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.isPlaying = false
            }
        }

        Task {
            let strip = await VideoEngine.generateFilmstrip(from: asset, duration: info.durationSeconds)
            self.filmstrip = strip
            if self.uhdSplitEnabled {
                self.schedulePreviewRefresh()
            }
        }
    }

    private func cleanupPlayerObservers() {
        if let player, let timeObserver {
            player.removeTimeObserver(timeObserver)
        }
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
        }
        timeObserver = nil
        endObserver = nil
    }

    // MARK: - Transport

    func togglePlay() {
        guard let player else { return }
        if isPlaying {
            player.pause()
            isPlaying = false
            schedulePreviewRefresh()
        } else {
            if currentTime >= duration - 0.05 {
                seek(to: 0)
            }
            player.play()
            isPlaying = true
        }
    }

    func seek(to seconds: Double) {
        guard let player else { return }
        let clamped = max(0, min(duration, seconds))
        currentTime = clamped
        let cm = CMTime(seconds: clamped, preferredTimescale: 60000)
        player.seek(to: cm, toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] _ in
            Task { @MainActor in
                self?.schedulePreviewRefresh()
            }
        }
    }

    func stepFrames(_ count: Int) {
        if isPlaying { togglePlay() }
        let delta = Double(count) / max(1, fps)
        seek(to: currentTime + delta)
    }

    func stepSeconds(_ delta: Double) {
        if isPlaying { togglePlay() }
        seek(to: currentTime + delta)
    }

    func markIn() {
        inTime = min(currentTime, max(0, outTime - 0.1))
    }

    func markOut() {
        outTime = max(currentTime, min(duration, inTime + 0.1))
    }

    // MARK: - Aperçu Avant / Après Ultra HD

    func schedulePreviewRefresh() {
        previewTask?.cancel()
        guard uhdEnabled, uhdSplitEnabled, !isPlaying, let asset = currentAsset else {
            if !uhdSplitEnabled { splitPreviewImage = nil }
            return
        }

        let targetTime = currentTime
        let xform = transform
        let scale = uhdScale
        let split = uhdSplitRatio

        previewTask = Task {
            try? await Task.sleep(nanoseconds: 90_000_000)
            guard !Task.isCancelled else { return }
            isRenderingPreview = true
            defer { isRenderingPreview = false }

            do {
                let raw = try await VideoEngine.captureFrame(from: asset, at: targetTime, transform: xform)
                guard !Task.isCancelled else { return }
                let composite = await Task.detached(priority: .userInitiated) {
                    let enhanced = UltraHDEnhancer.shared.enhance(raw, scale: scale, previewOnly: true)
                    let splitImg = UltraHDEnhancer.shared.splitPreview(raw: raw, enhanced: enhanced, splitRatio: split)
                    return NSImage(cgImage: splitImg, size: NSSize(width: splitImg.width, height: splitImg.height))
                }.value
                guard !Task.isCancelled else { return }
                self.splitPreviewImage = composite
            } catch {
                // Ignorer si annulé pendant un scrubbing rapide
            }
        }
    }

    // MARK: - Capture unitaire

    func captureCurrentFrame() {
        guard let asset = currentAsset, let video = activeVideo else { return }

        let panel = NSSavePanel()
        let base = URL(fileURLWithPath: video.title).deletingPathExtension().lastPathComponent
        panel.nameFieldStringValue = "\(base)_\(currentFrameIndex).\(exportFormat.fileExtension)"
        panel.allowedContentTypes = [exportFormat.utType]
        panel.canCreateDirectories = true

        guard panel.runModal() == .OK, let destURL = panel.url else { return }

        let t = currentTime
        let fmt = exportFormat
        let qual = jpegQuality
        let xform = transform
        let useUHD = uhdEnabled
        let scale = uhdScale
        let meta = metadata
        let incExif = includeDateExif
        let incGPS = includeGPS
        let copyClip = copyToClipboard

        activeCaptures += 1
        Task {
            defer { activeCaptures -= 1 }
            do {
                let raw = try await VideoEngine.captureFrame(from: asset, at: t, transform: xform)
                let finalCG = await Task.detached(priority: .userInitiated) {
                    useUHD ? UltraHDEnhancer.shared.enhance(raw, scale: scale, previewOnly: false) : raw
                }.value

                try ExportService.writeImage(
                    finalCG,
                    to: destURL,
                    format: fmt,
                    quality: qual,
                    metadata: meta,
                    offsetSeconds: t,
                    includeDateExif: incExif,
                    includeGPS: incGPS
                )

                if copyClip {
                    ExportService.copyToClipboard(finalCG)
                }

                let thumb = NSImage(cgImage: finalCG, size: NSSize(width: finalCG.width, height: finalCG.height))
                recentCaptures.insert(CapturedFrame(
                    fileURL: destURL,
                    thumbnail: thumb,
                    timecode: TimecodeFormatter.full(t),
                    format: fmt,
                    width: finalCG.width,
                    height: finalCG.height,
                    enhanced: useUHD
                ), at: 0)

                showToast(L10nStore.shared.tf("toast.captured", destURL.lastPathComponent))
            } catch {
                showToast(L10nStore.shared.tf("toast.error", error.localizedDescription))
            }
        }
    }

    // MARK: - Extraction par lot (Batch)

    func runBatchExport() {
        guard let asset = currentAsset, let video = activeVideo else { return }

        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.prompt = L10nStore.shared.t("batch.run")

        guard panel.runModal() == .OK, let folderURL = panel.url else { return }

        let base = URL(fileURLWithPath: video.title).deletingPathExtension().lastPathComponent
        let start = min(inTime, outTime)
        let end = max(inTime, outTime)
        let interval = max(0.05, batchIntervalSeconds)
        let fmt = exportFormat
        let qual = jpegQuality
        let xform = transform
        let useUHD = uhdEnabled
        let scale = uhdScale
        let meta = metadata
        let incExif = includeDateExif
        let incGPS = includeGPS
        let priority: TaskPriority = batchRunInBackground ? .utility : .userInitiated

        isBatchRunning = true
        batchProgress = 0

        batchTask?.cancel()
        batchTask = Task.detached(priority: priority) { [weak self] in
            do {
                let items = try await ExportService.exportBatch(
                    asset: asset,
                    baseName: base,
                    inTime: start,
                    outTime: end,
                    intervalSeconds: interval,
                    folderURL: folderURL,
                    format: fmt,
                    quality: qual,
                    transform: xform,
                    uhdEnabled: useUHD,
                    uhdScale: scale,
                    metadata: meta,
                    includeDateExif: incExif,
                    includeGPS: incGPS,
                    progress: { p in
                        Task { @MainActor in self?.batchProgress = p }
                    }
                )
                await MainActor.run {
                    guard let self else { return }
                    self.isBatchRunning = false
                    self.recentCaptures.insert(contentsOf: items.reversed(), at: 0)
                    self.showToast(L10nStore.shared.tf("toast.batch.done", items.count))
                }
            } catch {
                await MainActor.run {
                    guard let self else { return }
                    self.isBatchRunning = false
                    if !(error is CancellationError) {
                        self.showToast(L10nStore.shared.tf("toast.error", error.localizedDescription))
                    }
                }
            }
        }
    }

    func cancelBatch() {
        batchTask?.cancel()
        isBatchRunning = false
    }

    // MARK: - GIF animé / MP4 Loop

    func generateAnimation() {
        guard let asset = currentAsset, let video = activeVideo else { return }
        let base = URL(fileURLWithPath: video.title).deletingPathExtension().lastPathComponent
        let ext = animKind == .gif ? "gif" : "mp4"

        let panel = NSSavePanel()
        panel.nameFieldStringValue = "\(base)_clip.\(ext)"
        panel.allowedContentTypes = [animKind == .gif ? .gif : .mpeg4Movie]
        panel.canCreateDirectories = true

        guard panel.runModal() == .OK, let destURL = panel.url else { return }

        let start = min(inTime, outTime)
        let end = max(inTime, outTime)
        let targetFPS = animFPS
        let kind = animKind
        let loop = animLoopForever
        let xform = transform

        isAnimRunning = true
        animProgress = 0

        Task.detached(priority: .userInitiated) { [weak self] in
            do {
                if kind == .gif {
                    try await ExportService.exportGIF(
                        asset: asset, inTime: start, outTime: end,
                        fps: targetFPS, loopForever: loop, transform: xform, to: destURL
                    ) { p in
                        Task { @MainActor in self?.animProgress = p }
                    }
                } else {
                    try await ExportService.exportMP4Loop(
                        asset: asset, inTime: start, outTime: end,
                        fps: targetFPS, transform: xform, to: destURL
                    ) { p in
                        Task { @MainActor in self?.animProgress = p }
                    }
                }
                await MainActor.run {
                    self?.isAnimRunning = false
                    self?.showToast(L10nStore.shared.tf("toast.anim.done", destURL.lastPathComponent))
                }
            } catch {
                await MainActor.run {
                    self?.isAnimRunning = false
                    self?.showToast(L10nStore.shared.tf("toast.error", error.localizedDescription))
                }
            }
        }
    }

    func showToast(_ message: String) {
        toastTask?.cancel()
        toastMessage = message
        toastTask = Task {
            try? await Task.sleep(nanoseconds: 2_600_000_000)
            guard !Task.isCancelled else { return }
            toastMessage = nil
        }
    }
}
