import AppKit
@preconcurrency import AVFoundation
import CoreImage
import Foundation
@preconcurrency import Photos

enum VideoEngineError: LocalizedError {
    case unreadableAsset
    case noVideoTrack
    case frameExtractionFailed
    case photosAccessDenied

    var errorDescription: String? {
        switch self {
        case .unreadableAsset: return L10nTable.current("err.asset")
        case .noVideoTrack: return L10nTable.current("err.track")
        case .frameExtractionFailed: return L10nTable.current("err.frame")
        case .photosAccessDenied: return L10nTable.current("err.photos")
        }
    }
}

struct LoadedVideoInfo: Sendable {
    let url: URL
    let width: Int
    let height: Int
    let fps: Double
    let durationSeconds: Double
    let codec: String
    let metadata: FrameMetadata
}

enum VideoEngine {
    private static let ciContext = CIContext(options: [.useSoftwareRenderer: false])

    static func inspect(url: URL) async throws -> LoadedVideoInfo {
        let asset = AVURLAsset(url: url)
        let playable = try await asset.load(.isPlayable)
        guard playable else { throw VideoEngineError.unreadableAsset }

        let tracks = try await asset.loadTracks(withMediaType: .video)
        guard let track = tracks.first else { throw VideoEngineError.noVideoTrack }

        let naturalSize = try await track.load(.naturalSize)
        let preferredTransform = try await track.load(.preferredTransform)
        let transformedSize = naturalSize.applying(preferredTransform)
        let w = max(1, Int(abs(transformedSize.width).rounded()))
        let h = max(1, Int(abs(transformedSize.height).rounded()))

        let nominalFPS = try await track.load(.nominalFrameRate)
        let fps = nominalFPS > 0 ? Double(nominalFPS) : 30.0
        let durationCM = try await asset.load(.duration)
        let duration = max(0.0, durationCM.seconds.isFinite ? durationCM.seconds : 0.0)

        let formatDescriptions = try await track.load(.formatDescriptions)
        let codec = codecName(from: formatDescriptions.first)

        let metadataItems = try await asset.load(.commonMetadata)
        let meta = await extractMetadata(from: metadataItems, fileURL: url)

        return LoadedVideoInfo(
            url: url,
            width: w,
            height: h,
            fps: fps,
            durationSeconds: duration,
            codec: codec,
            metadata: meta
        )
    }

    static func captureFrame(
        from asset: AVAsset,
        at seconds: Double,
        transform: VideoTransform
    ) async throws -> CGImage {
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = .zero

        let cmTime = CMTime(seconds: max(0, seconds), preferredTimescale: 60000)
        let rawImage: CGImage = try await withCheckedThrowingContinuation { cont in
            generator.generateCGImageAsynchronously(for: cmTime) { cg, _, err in
                if let cg {
                    cont.resume(returning: cg)
                } else {
                    cont.resume(throwing: err ?? VideoEngineError.frameExtractionFailed)
                }
            }
        }
        return applyTransform(transform, to: rawImage)
    }

    static func generateFilmstrip(from asset: AVAsset, duration: Double, count: Int = 18) async -> [NSImage] {
        guard duration > 0, count > 0 else { return [] }
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 180, height: 120)
        generator.requestedTimeToleranceBefore = CMTime(seconds: 0.25, preferredTimescale: 600)
        generator.requestedTimeToleranceAfter = CMTime(seconds: 0.25, preferredTimescale: 600)

        var results: [NSImage] = []
        results.reserveCapacity(count)

        for i in 0..<count {
            let ratio = count == 1 ? 0.5 : Double(i) / Double(count - 1)
            let t = CMTime(seconds: duration * ratio, preferredTimescale: 600)
            if let cg = try? await generator.image(at: t).image {
                results.append(NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height)))
            }
        }
        return results
    }

    static func applyTransform(_ transform: VideoTransform, to image: CGImage) -> CGImage {
        guard !transform.isIdentity else { return image }
        var ci = CIImage(cgImage: image)

        // Rotation dans le sens horaire en degrés (CIImage utilise radians anti-horaires)
        let steps = ((transform.rotationSteps % 4) + 4) % 4
        if steps != 0 {
            let w = ci.extent.width
            let h = ci.extent.height
            let angle = -CGFloat(steps) * (.pi / 2)
            var t = CGAffineTransform(translationX: -w / 2, y: -h / 2)
            t = t.rotated(by: angle)
            ci = ci.transformed(by: t)
            ci = ci.transformed(by: CGAffineTransform(translationX: -ci.extent.origin.x, y: -ci.extent.origin.y))
        }

        if transform.flipHorizontal || transform.flipVertical {
            let w = ci.extent.width
            let h = ci.extent.height
            let sx: CGFloat = transform.flipHorizontal ? -1 : 1
            let sy: CGFloat = transform.flipVertical ? -1 : 1
            let t = CGAffineTransform(translationX: transform.flipHorizontal ? w : 0, y: transform.flipVertical ? h : 0)
                .scaledBy(x: sx, y: sy)
            ci = ci.transformed(by: t)
        }

        let targetRect = ci.extent.integral
        return ciContext.createCGImage(ci, from: targetRect) ?? image
    }

    private static func codecName(from desc: CMFormatDescription?) -> String {
        guard let desc else { return "Video" }
        let sub = CMFormatDescriptionGetMediaSubType(desc)
        switch sub {
        case kCMVideoCodecType_HEVC, kCMVideoCodecType_HEVCWithAlpha: return "HEVC"
        case kCMVideoCodecType_H264: return "H.264"
        case kCMVideoCodecType_AppleProRes422, kCMVideoCodecType_AppleProRes422HQ,
             kCMVideoCodecType_AppleProRes422LT, kCMVideoCodecType_AppleProRes422Proxy,
             kCMVideoCodecType_AppleProRes4444, kCMVideoCodecType_AppleProRes4444XQ:
            return "ProRes"
        default:
            return "QuickTime"
        }
    }

    private static func extractMetadata(from items: [AVMetadataItem], fileURL: URL) async -> FrameMetadata {
        var meta = FrameMetadata()
        for item in items {
            if item.commonKey == .commonKeyCreationDate {
                if let d = try? await item.load(.dateValue) {
                    meta.baseCreationDate = d
                } else if let str = try? await item.load(.stringValue) {
                    meta.baseCreationDate = ISO8601DateFormatter().date(from: str)
                }
            } else if item.commonKey == .commonKeyLocation {
                if let locStr = try? await item.load(.stringValue),
                   let parsed = parseISO6709(locStr) {
                    meta.latitude = parsed.0
                    meta.longitude = parsed.1
                }
            } else if item.commonKey == .commonKeyMake {
                meta.make = try? await item.load(.stringValue)
            } else if item.commonKey == .commonKeyModel {
                meta.model = try? await item.load(.stringValue)
            }
        }
        if meta.baseCreationDate == nil, fileURL.isFileURL {
            let attrs = try? FileManager.default.attributesOfItem(atPath: fileURL.path)
            meta.baseCreationDate = attrs?[.creationDate] as? Date
        }
        return meta
    }

    /// Analyse une chaîne ISO 6709 de localisation Apple, ex. `+46.5470+011.8374+1200.00/`
    static func parseISO6709(_ s: String) -> (Double, Double)? {
        let pattern = #"^([+-]\d+(?:\.\d+)?)([+-]\d+(?:\.\d+)?)"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)),
              let r1 = Range(match.range(at: 1), in: s),
              let r2 = Range(match.range(at: 2), in: s),
              let lat = Double(s[r1]),
              let lon = Double(s[r2]) else {
            return nil
        }
        return (lat, lon)
    }
}

struct PhotosVideoEntry: Identifiable, Sendable {
    let id: String
    let title: String
    let width: Int
    let height: Int
    let duration: Double
    let creationDate: Date?
}

enum PhotosLibraryService {
    static func fetchVideos() async throws -> [PhotosVideoEntry] {
        let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        guard status == .authorized || status == .limited else {
            throw VideoEngineError.photosAccessDenied
        }

        let opts = PHFetchOptions()
        opts.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        opts.fetchLimit = 120
        let fetch = PHAsset.fetchAssets(with: .video, options: opts)

        var list: [PhotosVideoEntry] = []
        list.reserveCapacity(fetch.count)
        fetch.enumerateObjects { asset, _, _ in
            let name = PHAssetResource.assetResources(for: asset).first?.originalFilename ?? "Photos_\(asset.localIdentifier.prefix(8)).mov"
            list.append(PhotosVideoEntry(
                id: asset.localIdentifier,
                title: name,
                width: asset.pixelWidth,
                height: asset.pixelHeight,
                duration: asset.duration,
                creationDate: asset.creationDate
            ))
        }
        return list
    }

    static func resolveURL(for localIdentifier: String) async throws -> URL {
        let fetch = PHAsset.fetchAssets(withLocalIdentifiers: [localIdentifier], options: nil)
        guard let asset = fetch.firstObject else { throw VideoEngineError.unreadableAsset }

        let options = PHVideoRequestOptions()
        options.isNetworkAccessAllowed = true
        options.deliveryMode = .highQualityFormat

        return try await withCheckedThrowingContinuation { cont in
            PHImageManager.default().requestAVAsset(forVideo: asset, options: options) { avAsset, _, _ in
                if let urlAsset = avAsset as? AVURLAsset {
                    cont.resume(returning: urlAsset.url)
                } else {
                    cont.resume(throwing: VideoEngineError.unreadableAsset)
                }
            }
        }
    }
}
