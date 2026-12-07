import CoreGraphics
import CoreImage
import CoreML
import CoreVideo
import Foundation

/// Moteur d'amélioration Ultra HD local sans lissage artificiel :
/// - `1× Net` : micro-contraste de luminance non-destructif (préserve le grain et les pores).
/// - `2× UHD` : modèle CoreML `NomosSPAN2x` (`2xNomosUni_span_multijpg`, 2× natif).
/// - `4× Studio` : modèle CoreML `NomosPhoto4x` (`4xNomosWebPhoto_RealPLKSR`, restauration photo 4× fidèle aux peaux).
final class UltraHDEnhancer: @unchecked Sendable {
    static let shared = UltraHDEnhancer()

    private let ciContext = CIContext(options: [
        .workingColorSpace: CGColorSpace(name: CGColorSpace.sRGB) as Any,
        .useSoftwareRenderer: false
    ])
    private let lock = NSLock()
    private var model2x: MLModel?
    private var model4x: MLModel?
    private var attempted2x = false
    private var attempted4x = false

    private let tileIn = 256
    private let overlap = 16

    /// Présence des modèles, sans les charger : l'interface pose la question à chaque affichage, et charger un modèle
    /// CoreML (compilation pour le Neural Engine) coûte de la mémoire et du temps tant qu'aucune amélioration n'est lancée.
    var isCoreMLAvailable: Bool {
        ["NomosSPAN2x", "NomosPhoto4x"].contains { !Self.candidates(for: $0).isEmpty }
    }

    private static func candidates(for name: String) -> [URL] {
        [
            Bundle.main.url(forResource: name, withExtension: "mlmodelc"),
            Bundle.main.url(forResource: name, withExtension: "mlmodelc", subdirectory: "models"),
            URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
                .appendingPathComponent("Resources/models/\(name).mlmodelc")
        ].compactMap { $0 }.filter { FileManager.default.fileExists(atPath: $0.path) }
    }

    private func loadModel(named name: String) -> MLModel? {
        lock.lock()
        defer { lock.unlock() }

        if name == "NomosSPAN2x" {
            if attempted2x { return model2x }
            attempted2x = true
        } else if name == "NomosPhoto4x" {
            if attempted4x { return model4x }
            attempted4x = true
        }

        for candidate in Self.candidates(for: name) {
            let cfg = MLModelConfiguration()
            cfg.computeUnits = .all
            if let loaded = try? MLModel(contentsOf: candidate, configuration: cfg) {
                if name == "NomosSPAN2x" { model2x = loaded }
                if name == "NomosPhoto4x" { model4x = loaded }
                return loaded
            }
        }
        return nil
    }

    /// Améliore une image sans pré-débruitage lissant afin de préserver peaux, cheveux et micro-textures.
    func enhance(_ source: CGImage, scale: UltraHDScale, previewOnly: Bool = false) -> CGImage {
        let inputImage: CGImage
        if previewOnly, max(source.width, source.height) > 1280 {
            inputImage = downscale(source, maxDimension: 1280)
        } else {
            inputImage = source
        }

        switch scale {
        case .crisp1x:
            return applyNaturalMicroContrast(to: inputImage, radius: 0.75, intensity: 0.34, luminanceSharpness: 0.16)
        case .uhd2x:
            if let model = loadModel(named: "NomosSPAN2x"),
               let sr2x = runTiledCoreML(inputImage, model: model, modelScale: 2) {
                return applyNaturalMicroContrast(to: sr2x, radius: 0.65, intensity: 0.18, luminanceSharpness: 0.10)
            }
            let upscaled = lanczosResize(inputImage, width: inputImage.width * 2, height: inputImage.height * 2)
            return applyNaturalMicroContrast(to: upscaled, radius: 0.85, intensity: 0.36, luminanceSharpness: 0.20)
        case .studio4x:
            if let model = loadModel(named: "NomosPhoto4x"),
               let sr4x = runTiledCoreML(inputImage, model: model, modelScale: 4) {
                return applyNaturalMicroContrast(to: sr4x, radius: 0.70, intensity: 0.16, luminanceSharpness: 0.08)
            }
            let upscaled = lanczosResize(inputImage, width: inputImage.width * 4, height: inputImage.height * 4)
            return applyNaturalMicroContrast(to: upscaled, radius: 0.90, intensity: 0.40, luminanceSharpness: 0.22)
        }
    }

    /// Génère une image composite Avant (gauche) / Après Ultra HD (droite) pour la comparaison live.
    func splitPreview(raw: CGImage, enhanced: CGImage, splitRatio: Double) -> CGImage {
        let w = enhanced.width
        let h = enhanced.height
        let rawScaled = (raw.width == w && raw.height == h) ? raw : lanczosResize(raw, width: w, height: h)

        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        guard let ctx = CGContext(
            data: nil, width: w, height: h,
            bitsPerComponent: 8, bytesPerRow: 0, space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return enhanced }

        let fullRect = CGRect(x: 0, y: 0, width: w, height: h)
        ctx.draw(enhanced, in: fullRect)

        let clamped = max(0.0, min(1.0, splitRatio))
        let splitX = CGFloat(clamped) * CGFloat(w)
        ctx.saveGState()
        ctx.clip(to: CGRect(x: 0, y: 0, width: splitX, height: CGFloat(h)))
        ctx.draw(rawScaled, in: fullRect)
        ctx.restoreGState()

        return ctx.makeImage() ?? enhanced
    }

    // MARK: - Inférence CoreML par tuiles sans couture

    private func runTiledCoreML(_ image: CGImage, model: MLModel, modelScale: Int) -> CGImage? {
        let srcW = image.width
        let srcH = image.height
        let outW = srcW * modelScale
        let outH = srcH * modelScale

        let strideIn = tileIn - (overlap * 2)
        let cols = max(1, Int(ceil(Double(max(1, srcW - overlap * 2)) / Double(strideIn))))
        let rows = max(1, Int(ceil(Double(max(1, srcH - overlap * 2)) / Double(strideIn))))

        var accumR = [Float](repeating: 0, count: outW * outH)
        var accumG = [Float](repeating: 0, count: outW * outH)
        var accumB = [Float](repeating: 0, count: outW * outH)
        var accumW = [Float](repeating: 0, count: outW * outH)

        for row in 0..<rows {
            for col in 0..<cols {
                let x0 = min(max(0, col * strideIn), max(0, srcW - tileIn))
                let y0 = min(max(0, row * strideIn), max(0, srcH - tileIn))
                let validInW = min(tileIn, srcW - x0)
                let validInH = min(tileIn, srcH - y0)

                guard let tileBuffer = makeInputPixelBuffer(from: image, x: x0, y: y0, validW: validInW, validH: validInH),
                      let input = try? MLDictionaryFeatureProvider(dictionary: ["input_image": MLFeatureValue(pixelBuffer: tileBuffer)]),
                      let prediction = try? model.prediction(from: input),
                      let outBuffer = prediction.featureValue(for: "output_image")?.imageBufferValue else {
                    return nil
                }

                blendTile(
                    outBuffer,
                    modelScale: modelScale,
                    dstX: x0 * modelScale,
                    dstY: y0 * modelScale,
                    validOutW: validInW * modelScale,
                    validOutH: validInH * modelScale,
                    outW: outW,
                    outH: outH,
                    isLeftEdge: x0 == 0,
                    isRightEdge: x0 + validInW >= srcW,
                    isTopEdge: y0 == 0,
                    isBottomEdge: y0 + validInH >= srcH,
                    accumR: &accumR,
                    accumG: &accumG,
                    accumB: &accumB,
                    accumW: &accumW
                )
            }
        }

        var rgba = [UInt8](repeating: 255, count: outW * outH * 4)
        for i in 0..<(outW * outH) {
            let w = max(1e-5, accumW[i])
            rgba[i * 4 + 0] = UInt8(max(0, min(255, (accumR[i] / w).rounded())))
            rgba[i * 4 + 1] = UInt8(max(0, min(255, (accumG[i] / w).rounded())))
            rgba[i * 4 + 2] = UInt8(max(0, min(255, (accumB[i] / w).rounded())))
            rgba[i * 4 + 3] = 255
        }

        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        guard let provider = CGDataProvider(data: Data(rgba) as CFData) else { return nil }
        return CGImage(
            width: outW, height: outH,
            bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: outW * 4,
            space: cs,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
        )
    }

    private func makeInputPixelBuffer(from image: CGImage, x: Int, y: Int, validW: Int, validH: Int) -> CVPixelBuffer? {
        var pb: CVPixelBuffer?
        let attrs: [CFString: Any] = [
            kCVPixelBufferCGImageCompatibilityKey: true,
            kCVPixelBufferCGBitmapContextCompatibilityKey: true
        ]
        guard CVPixelBufferCreate(kCFAllocatorDefault, tileIn, tileIn, kCVPixelFormatType_32BGRA, attrs as CFDictionary, &pb) == kCVReturnSuccess,
              let buffer = pb else {
            return nil
        }

        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }

        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        guard let ctx = CGContext(
            data: CVPixelBufferGetBaseAddress(buffer),
            width: tileIn, height: tileIn,
            bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
            space: cs,
            bitmapInfo: CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
        ) else { return nil }

        ctx.setFillColor(CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: tileIn, height: tileIn))

        let cropRect = CGRect(x: x, y: y, width: validW, height: validH)
        if let cropped = image.cropping(to: cropRect) {
            ctx.draw(cropped, in: CGRect(x: 0, y: tileIn - validH, width: validW, height: validH))
        }
        return buffer
    }

    private func blendTile(
        _ buffer: CVPixelBuffer,
        modelScale: Int,
        dstX: Int,
        dstY: Int,
        validOutW: Int,
        validOutH: Int,
        outW: Int,
        outH: Int,
        isLeftEdge: Bool,
        isRightEdge: Bool,
        isTopEdge: Bool,
        isBottomEdge: Bool,
        accumR: inout [Float],
        accumG: inout [Float],
        accumB: inout [Float],
        accumW: inout [Float]
    ) {
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }

        guard let base = CVPixelBufferGetBaseAddress(buffer)?.assumingMemoryBound(to: UInt8.self) else { return }
        let bpr = CVPixelBufferGetBytesPerRow(buffer)
        let feather = Float(overlap * modelScale)

        for ty in 0..<validOutH {
            let gy = dstY + ty
            guard gy < outH else { continue }

            let wyTop: Float = isTopEdge ? 1.0 : min(1.0, Float(ty + 1) / feather)
            let wyBot: Float = isBottomEdge ? 1.0 : min(1.0, Float(validOutH - ty) / feather)
            let wy = min(wyTop, wyBot)

            let rowPtr = base + ty * bpr
            let dstRow = gy * outW

            for tx in 0..<validOutW {
                let gx = dstX + tx
                guard gx < outW else { continue }

                let wxLeft: Float = isLeftEdge ? 1.0 : min(1.0, Float(tx + 1) / feather)
                let wxRight: Float = isRightEdge ? 1.0 : min(1.0, Float(validOutW - tx) / feather)
                let w = max(0.01, min(wxLeft, wxRight) * wy)

                let px = tx * 4
                let b = Float(rowPtr[px + 0])
                let g = Float(rowPtr[px + 1])
                let r = Float(rowPtr[px + 2])

                let idx = dstRow + gx
                accumR[idx] += r * w
                accumG[idx] += g * w
                accumB[idx] += b * w
                accumW[idx] += w
            }
        }
    }

    // MARK: - Finition micro-contraste naturelle (sans débruitage lissant)

    private func applyNaturalMicroContrast(to image: CGImage, radius: Double, intensity: Double, luminanceSharpness: Double) -> CGImage {
        var ci = CIImage(cgImage: image)
        ci = ci.applyingFilter("CIUnsharpMask", parameters: [
            kCIInputRadiusKey: radius,
            kCIInputIntensityKey: intensity
        ])
        ci = ci.applyingFilter("CISharpenLuminance", parameters: [
            kCIInputSharpnessKey: luminanceSharpness
        ])
        return ciContext.createCGImage(ci, from: ci.extent) ?? image
    }

    private func lanczosResize(_ image: CGImage, width: Int, height: Int) -> CGImage {
        let sx = CGFloat(width) / CGFloat(max(1, image.width))
        let sy = CGFloat(height) / CGFloat(max(1, image.height))
        let ci = CIImage(cgImage: image)
            .applyingFilter("CILanczosScaleTransform", parameters: [
                kCIInputScaleKey: sy,
                kCIInputAspectRatioKey: sx / sy
            ])
        let rect = CGRect(x: 0, y: 0, width: width, height: height)
        return ciContext.createCGImage(ci, from: rect) ?? image
    }

    private func downscale(_ image: CGImage, maxDimension: Int) -> CGImage {
        let ratio = Double(maxDimension) / Double(max(image.width, image.height))
        let w = max(1, Int((Double(image.width) * ratio).rounded()))
        let h = max(1, Int((Double(image.height) * ratio).rounded()))
        return lanczosResize(image, width: w, height: h)
    }
}
