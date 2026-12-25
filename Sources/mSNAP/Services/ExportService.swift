import AppKit
@preconcurrency import AVFoundation
import CoreGraphics
import CoreImage
import CoreVideo
import Foundation
import ImageIO
import UniformTypeIdentifiers

enum ExportError: LocalizedError {
    case destinationFailed
    case writeFailed
    case invalidRange
    case videoWriterFailed

    var errorDescription: String? {
        switch self {
        case .destinationFailed: return L10nTable.current("err.destination")
        case .writeFailed: return L10nTable.current("err.write")
        case .invalidRange: return L10nTable.current("err.range")
        case .videoWriterFailed: return L10nTable.current("err.writer")
        }
    }
}

enum ExportService {
    static func writeImage(
        _ cgImage: CGImage,
        to url: URL,
        format: ImageExportFormat,
        quality: Double,
        metadata: FrameMetadata?,
        offsetSeconds: Double,
        includeDateExif: Bool,
        includeGPS: Bool
    ) throws {
        guard let dest = CGImageDestinationCreateWithURL(url as CFURL, format.utType.identifier as CFString, 1, nil) else {
            throw ExportError.destinationFailed
        }

        var props: [CFString: Any] = [:]
        if format.supportsQuality {
            props[kCGImageDestinationLossyCompressionQuality] = max(0.1, min(1.0, quality))
        }

        if let metadata {
            // Vidéo sans date (lien HTTP, par exemple) : aucune date n'est inventée.
            if includeDateExif, metadata.baseCreationDate != nil {
                let exifDate = metadata.exifDateString(atOffsetSeconds: offsetSeconds)
                let iptcDate = metadata.iptcDateString(atOffsetSeconds: offsetSeconds)
                props[kCGImagePropertyExifDictionary] = [
                    kCGImagePropertyExifDateTimeOriginal: exifDate,
                    kCGImagePropertyExifDateTimeDigitized: exifDate
                ]
                props[kCGImagePropertyTIFFDictionary] = [
                    kCGImagePropertyTIFFDateTime: exifDate,
                    kCGImagePropertyTIFFMake: metadata.make as Any,
                    kCGImagePropertyTIFFModel: metadata.model as Any
                ].compactMapValues { $0 }
                props[kCGImagePropertyIPTCDictionary] = [
                    kCGImagePropertyIPTCDateCreated: iptcDate.replacingOccurrences(of: "-", with: "")
                ]
            }

            if includeGPS, let lat = metadata.latitude, let lon = metadata.longitude {
                props[kCGImagePropertyGPSDictionary] = [
                    kCGImagePropertyGPSLatitude: abs(lat),
                    kCGImagePropertyGPSLatitudeRef: lat >= 0 ? "N" : "S",
                    kCGImagePropertyGPSLongitude: abs(lon),
                    kCGImagePropertyGPSLongitudeRef: lon >= 0 ? "E" : "W"
                ]
            }
        }

        CGImageDestinationAddImage(dest, cgImage, props as CFDictionary)
        guard CGImageDestinationFinalize(dest) else {
            throw ExportError.writeFailed
        }
    }

    @MainActor
    static func copyToClipboard(_ cgImage: CGImage) {
        let img = NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.writeObjects([img])
    }

    static func exportBatch(
        asset: AVAsset,
        baseName: String,
        inTime: Double,
        outTime: Double,
        intervalSeconds: Double,
        folderURL: URL,
        format: ImageExportFormat,
        quality: Double,
        transform: VideoTransform,
        uhdEnabled: Bool,
        uhdScale: UltraHDScale,
        metadata: FrameMetadata?,
        includeDateExif: Bool,
        includeGPS: Bool,
        progress: @escaping @Sendable (Double) -> Void
    ) async throws -> [CapturedFrame] {
        guard outTime > inTime, intervalSeconds > 0 else { throw ExportError.invalidRange }

        var timestamps: [Double] = []
        var cur = inTime
        while cur <= outTime + 0.0001 {
            timestamps.append(cur)
            cur += intervalSeconds
        }
        guard !timestamps.isEmpty else { throw ExportError.invalidRange }

        var exported: [CapturedFrame] = []
        var number = 0
        for (idx, t) in timestamps.enumerated() {
            try Task.checkCancellation()
            let raw = try await VideoEngine.captureFrame(from: asset, at: t, transform: transform)
            let finalImg = uhdEnabled ? UltraHDEnhancer.shared.enhance(raw, scale: uhdScale) : raw

            // Numéro libre suivant : un lot précédent dans le même dossier n'est jamais écrasé.
            var destURL: URL
            repeat {
                number += 1
                let fileName = String(format: "%@_batch_%04d.%@", baseName, number, format.fileExtension)
                destURL = folderURL.appendingPathComponent(fileName)
            } while FileManager.default.fileExists(atPath: destURL.path)
            try writeImage(
                finalImg,
                to: destURL,
                format: format,
                quality: quality,
                metadata: metadata,
                offsetSeconds: t,
                includeDateExif: includeDateExif,
                includeGPS: includeGPS
            )

            let thumb = NSImage(cgImage: finalImg, size: NSSize(width: finalImg.width, height: finalImg.height))
            exported.append(CapturedFrame(
                fileURL: destURL,
                thumbnail: thumb,
                timecode: TimecodeFormatter.full(t),
                format: format,
                width: finalImg.width,
                height: finalImg.height,
                enhanced: uhdEnabled
            ))
            progress(Double(idx + 1) / Double(timestamps.count))
        }
        return exported
    }

    static func exportGIF(
        asset: AVAsset,
        inTime: Double,
        outTime: Double,
        fps: Double,
        loopForever: Bool,
        transform: VideoTransform,
        to url: URL,
        progress: @escaping @Sendable (Double) -> Void
    ) async throws {
        guard outTime > inTime, fps > 0 else { throw ExportError.invalidRange }
        let step = 1.0 / fps
        var times: [Double] = []
        var t = inTime
        while t <= outTime && times.count < 300 {
            times.append(t)
            t += step
        }
        guard !times.isEmpty else { throw ExportError.invalidRange }

        guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.gif.identifier as CFString, times.count, nil) else {
            throw ExportError.destinationFailed
        }

        // Sans extension de boucle, le GIF se joue une seule fois (un compteur à 1 le ferait jouer deux fois).
        if loopForever {
            let gifProps: [CFString: Any] = [
                kCGImagePropertyGIFDictionary: [
                    kCGImagePropertyGIFLoopCount: 0
                ]
            ]
            CGImageDestinationSetProperties(dest, gifProps as CFDictionary)
        }

        let frameProps: [CFString: Any] = [
            kCGImagePropertyGIFDictionary: [
                kCGImagePropertyGIFDelayTime: step
            ]
        ]

        for (idx, sec) in times.enumerated() {
            try Task.checkCancellation()
            let frame = try await VideoEngine.captureFrame(from: asset, at: sec, transform: transform)
            let resized = downscaleForGIF(frame, maxWidth: 960)
            CGImageDestinationAddImage(dest, resized, frameProps as CFDictionary)
            progress(Double(idx + 1) / Double(times.count))
        }

        guard CGImageDestinationFinalize(dest) else {
            throw ExportError.writeFailed
        }
    }

    static func exportMP4Loop(
        asset: AVAsset,
        inTime: Double,
        outTime: Double,
        fps: Double,
        transform: VideoTransform,
        to url: URL,
        progress: @escaping @Sendable (Double) -> Void
    ) async throws {
        guard outTime > inTime, fps > 0 else { throw ExportError.invalidRange }
        try? FileManager.default.removeItem(at: url)

        let first = try await VideoEngine.captureFrame(from: asset, at: inTime, transform: transform)
        let evenW = max(2, (first.width / 2) * 2)
        let evenH = max(2, (first.height / 2) * 2)

        let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        let settings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: evenW,
            AVVideoHeightKey: evenH
        ]
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
        input.expectsMediaDataInRealTime = false

        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: input,
            sourcePixelBufferAttributes: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
                kCVPixelBufferWidthKey as String: evenW,
                kCVPixelBufferHeightKey as String: evenH
            ]
        )

        guard writer.canAdd(input) else { throw ExportError.videoWriterFailed }
        writer.add(input)
        writer.startWriting()
        writer.startSession(atSourceTime: .zero)

        let step = 1.0 / fps
        let frameCount = max(1, Int(((outTime - inTime) * fps).rounded()))
        let timescale: Int32 = 600

        for idx in 0..<frameCount {
            try Task.checkCancellation()
            while !input.isReadyForMoreMediaData {
                try await Task.sleep(nanoseconds: 10_000_000)
            }
            let srcTime = inTime + Double(idx) * step
            let cg = try await VideoEngine.captureFrame(from: asset, at: srcTime, transform: transform)
            if let pb = pixelBuffer(from: cg, width: evenW, height: evenH) {
                let pts = CMTime(seconds: Double(idx) * step, preferredTimescale: timescale)
                adaptor.append(pb, withPresentationTime: pts)
            }
            progress(Double(idx + 1) / Double(frameCount))
        }

        input.markAsFinished()
        await writer.finishWriting()
        if writer.status != .completed {
            throw writer.error ?? ExportError.videoWriterFailed
        }
    }

    private static func downscaleForGIF(_ image: CGImage, maxWidth: Int) -> CGImage {
        guard image.width > maxWidth else { return image }
        let ratio = Double(maxWidth) / Double(image.width)
        let targetH = max(1, Int((Double(image.height) * ratio).rounded()))
        let ci = CIImage(cgImage: image)
            .applyingFilter("CILanczosScaleTransform", parameters: [
                kCIInputScaleKey: ratio,
                kCIInputAspectRatioKey: 1.0
            ])
        let ctx = CIContext()
        return ctx.createCGImage(ci, from: CGRect(x: 0, y: 0, width: maxWidth, height: targetH)) ?? image
    }

    private static func pixelBuffer(from cg: CGImage, width: Int, height: Int) -> CVPixelBuffer? {
        var pb: CVPixelBuffer?
        let attrs: [CFString: Any] = [
            kCVPixelBufferCGImageCompatibilityKey: true,
            kCVPixelBufferCGBitmapContextCompatibilityKey: true
        ]
        guard CVPixelBufferCreate(kCFAllocatorDefault, width, height, kCVPixelFormatType_32BGRA, attrs as CFDictionary, &pb) == kCVReturnSuccess,
              let buffer = pb else { return nil }
        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        guard let ctx = CGContext(
            data: CVPixelBufferGetBaseAddress(buffer),
            width: width, height: height,
            bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
            space: cs,
            bitmapInfo: CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
        ) else { return nil }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: width, height: height))
        return buffer
    }
}
