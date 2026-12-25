import AVFoundation
import CoreGraphics
import ImageIO
import XCTest
@testable import mSNAP

final class SnapTests: XCTestCase {
    func testLocalizationParityAllFourLanguages() {
        let baseKeys = Set(L10nTable.strings[.fr]?.keys.map { $0 } ?? [])
        XCTAssertFalse(baseKeys.isEmpty)
        for lang in AppLanguage.allCases {
            let keys = Set(L10nTable.strings[lang]?.keys.map { $0 } ?? [])
            XCTAssertEqual(keys, baseKeys, "Missing or extra L10n keys for \(lang.rawValue)")
        }
    }

    func testISO6709ParsingAndExifDateOffset() {
        let parsed = VideoEngine.parseISO6709("+46.5470+011.8374+1200.00/")
        XCTAssertNotNil(parsed)
        XCTAssertEqual(parsed?.0 ?? 0, 46.5470, accuracy: 0.0001)
        XCTAssertEqual(parsed?.1 ?? 0, 11.8374, accuracy: 0.0001)

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        let date = cal.date(from: DateComponents(year: 2026, month: 8, day: 14, hour: 10, minute: 0, second: 0))!
        let meta = FrameMetadata(baseCreationDate: date, latitude: 46.5470, longitude: 11.8374)
        XCTAssertFalse(meta.exifDateString(atOffsetSeconds: 12.0).isEmpty)
        XCTAssertNotNil(meta.formattedLatitude)
        XCTAssertNotNil(meta.formattedLongitude)
    }

    func testTransformRotationAndFlipDimensions() {
        let src = makeTestImage(width: 160, height: 90)
        var xform = VideoTransform()
        xform.rotateRight()
        let rot90 = VideoEngine.applyTransform(xform, to: src)
        XCTAssertEqual(rot90.width, 90)
        XCTAssertEqual(rot90.height, 160)

        xform.flipHorizontal = true
        let flipped = VideoEngine.applyTransform(xform, to: src)
        XCTAssertEqual(flipped.width, 90)
        XCTAssertEqual(flipped.height, 160)
    }

    func testUltraHDEnhancerModelAndScales() {
        let src = makeTestImage(width: 128, height: 96)
        let enhancer = UltraHDEnhancer.shared
        XCTAssertTrue(enhancer.isCoreMLAvailable, "Nomos CoreML models should load in tests")

        let out1x = enhancer.enhance(src, scale: .crisp1x)
        XCTAssertEqual(out1x.width, 128)
        XCTAssertEqual(out1x.height, 96)

        let out2x = enhancer.enhance(src, scale: .uhd2x)
        XCTAssertEqual(out2x.width, 256)
        XCTAssertEqual(out2x.height, 192)

        let out4x = enhancer.enhance(src, scale: .studio4x)
        XCTAssertEqual(out4x.width, 512)
        XCTAssertEqual(out4x.height, 384)

        let split = enhancer.splitPreview(raw: src, enhanced: out2x, splitRatio: 0.5)
        XCTAssertEqual(split.width, 256)
        XCTAssertEqual(split.height, 192)
    }

    func testExportAllImageFormatsWithMetadata() throws {
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmp) }

        let src = makeTestImage(width: 120, height: 80)
        let meta = FrameMetadata(baseCreationDate: Date(), latitude: 43.7, longitude: 7.25, make: "Apple", model: "Mac")

        for fmt in ImageExportFormat.allCases {
            let outURL = tmp.appendingPathComponent("test.\(fmt.fileExtension)")
            try ExportService.writeImage(
                src, to: outURL, format: fmt, quality: 0.9,
                metadata: meta, offsetSeconds: 3.5,
                includeDateExif: true, includeGPS: true
            )
            XCTAssertTrue(FileManager.default.fileExists(atPath: outURL.path))
            let imgSrc = CGImageSourceCreateWithURL(outURL as CFURL, nil)
            XCTAssertNotNil(imgSrc)
            if fmt != .png, let props = CGImageSourceCopyPropertiesAtIndex(imgSrc!, 0, nil) as? [CFString: Any] {
                XCTAssertNotNil(props[kCGImagePropertyExifDictionary])
                XCTAssertNotNil(props[kCGImagePropertyGPSDictionary])
            }
        }
    }

    func testVideoInspectionAndBatchAndGifExport() async throws {
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmp) }

        let videoURL = tmp.appendingPathComponent("sample.mp4")
        try await createSampleMP4(at: videoURL, width: 160, height: 120, frameCount: 12, fps: 12)

        let info = try await VideoEngine.inspect(url: videoURL)
        XCTAssertEqual(info.width, 160)
        XCTAssertEqual(info.height, 120)
        XCTAssertGreaterThan(info.durationSeconds, 0.5)

        let asset = AVURLAsset(url: videoURL)
        let frame = try await VideoEngine.captureFrame(from: asset, at: 0.25, transform: VideoTransform())
        XCTAssertEqual(frame.width, 160)
        XCTAssertEqual(frame.height, 120)

        let batchDir = tmp.appendingPathComponent("batch")
        try FileManager.default.createDirectory(at: batchDir, withIntermediateDirectories: true)
        let batch = try await ExportService.exportBatch(
            asset: asset,
            baseName: "sample",
            inTime: 0.0,
            outTime: 0.6,
            intervalSeconds: 0.3,
            folderURL: batchDir,
            format: .png,
            quality: 0.95,
            transform: VideoTransform(),
            uhdEnabled: false,
            uhdScale: .uhd2x,
            metadata: info.metadata,
            includeDateExif: true,
            includeGPS: false,
            progress: { _ in }
        )
        XCTAssertGreaterThanOrEqual(batch.count, 2)

        let gifURL = tmp.appendingPathComponent("out.gif")
        try await ExportService.exportGIF(
            asset: asset, inTime: 0.0, outTime: 0.5, fps: 6, loopForever: true,
            transform: VideoTransform(), to: gifURL, progress: { _ in }
        )
        XCTAssertTrue(FileManager.default.fileExists(atPath: gifURL.path))
    }

    func testBatchNeverOverwritesAndGifPlaysOnceWithoutLoop() async throws {
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmp) }
        let videoURL = tmp.appendingPathComponent("sample.mp4")
        try await createSampleMP4(at: videoURL, width: 160, height: 120, frameCount: 12, fps: 12)
        let asset = AVURLAsset(url: videoURL)

        func batch() async throws -> [CapturedFrame] {
            try await ExportService.exportBatch(
                asset: asset, baseName: "s", inTime: 0, outTime: 0.5, intervalSeconds: 0.25, folderURL: tmp,
                format: .png, quality: 1, transform: VideoTransform(), uhdEnabled: false, uhdScale: .uhd2x,
                metadata: nil, includeDateExif: false, includeGPS: false, progress: { _ in })
        }
        let first = try await batch(), second = try await batch()
        XCTAssertTrue(Set(first.map(\.fileURL)).isDisjoint(with: second.map(\.fileURL)))
        XCTAssertEqual(second.first?.fileURL.lastPathComponent, "s_batch_0004.png")

        for loop in [true, false] {
            let gif = tmp.appendingPathComponent("loop-\(loop).gif")
            try await ExportService.exportGIF(asset: asset, inTime: 0, outTime: 0.5, fps: 6, loopForever: loop,
                                              transform: VideoTransform(), to: gif, progress: { _ in })
            let data = try Data(contentsOf: gif)
            XCTAssertEqual(data.range(of: Data("NETSCAPE2.0".utf8)) != nil, loop)
        }
    }

    func testNoInventedDateWhenVideoHasNone() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).jpg")
        defer { try? FileManager.default.removeItem(at: url) }
        try ExportService.writeImage(makeTestImage(width: 64, height: 48), to: url, format: .jpeg, quality: 0.9,
                                     metadata: FrameMetadata(), offsetSeconds: 1, includeDateExif: true, includeGPS: true)
        let src = try XCTUnwrap(CGImageSourceCreateWithURL(url as CFURL, nil))
        let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any]
        let exif = props?[kCGImagePropertyExifDictionary] as? [CFString: Any]
        XCTAssertNil(exif?[kCGImagePropertyExifDateTimeOriginal])
    }

    @MainActor
    func testRotatedPictureFitsTheStage() {
        var xform = VideoTransform()
        let stage = CGSize(width: 800, height: 600)
        XCTAssertEqual(PlayerStageView.fittedSize(width: 1920, height: 1080, transform: xform, in: stage), CGSize(width: 800, height: 450))
        xform.rotateRight()
        let turned = PlayerStageView.fittedSize(width: 1920, height: 1080, transform: xform, in: stage)
        XCTAssertEqual(turned.width, 337.5, accuracy: 0.01)
        XCTAssertEqual(turned.height, 600, accuracy: 0.01)
    }

    private func makeTestImage(width: Int, height: Int) -> CGImage {
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        let ctx = CGContext(
            data: nil, width: width, height: height,
            bitsPerComponent: 8, bytesPerRow: 0, space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        ctx.setFillColor(CGColor(srgbRed: 0.82, green: 0.38, blue: 0.18, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        ctx.setFillColor(CGColor(srgbRed: 0.15, green: 0.14, blue: 0.13, alpha: 1))
        ctx.fill(CGRect(x: 20, y: 20, width: width / 2, height: height / 2))
        return ctx.makeImage()!
    }

    private func createSampleMP4(at url: URL, width: Int, height: Int, frameCount: Int, fps: Int) async throws {
        let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: width,
            AVVideoHeightKey: height
        ])
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: input,
            sourcePixelBufferAttributes: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
                kCVPixelBufferWidthKey as String: width,
                kCVPixelBufferHeightKey as String: height
            ]
        )
        writer.add(input)
        writer.startWriting()
        writer.startSession(atSourceTime: .zero)

        let cg = makeTestImage(width: width, height: height)
        for i in 0..<frameCount {
            while !input.isReadyForMoreMediaData {
                try await Task.sleep(nanoseconds: 5_000_000)
            }
            var pb: CVPixelBuffer?
            CVPixelBufferCreate(kCFAllocatorDefault, width, height, kCVPixelFormatType_32BGRA, nil, &pb)
            if let pb {
                CVPixelBufferLockBaseAddress(pb, [])
                if let ctx = CGContext(
                    data: CVPixelBufferGetBaseAddress(pb),
                    width: width, height: height,
                    bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(pb),
                    space: CGColorSpace(name: CGColorSpace.sRGB)!,
                    bitmapInfo: CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
                ) {
                    ctx.draw(cg, in: CGRect(x: 0, y: 0, width: width, height: height))
                }
                CVPixelBufferUnlockBaseAddress(pb, [])
                adaptor.append(pb, withPresentationTime: CMTime(value: CMTimeValue(i), timescale: CMTimeScale(fps)))
            }
        }
        input.markAsFinished()
        await writer.finishWriting()
    }
}
