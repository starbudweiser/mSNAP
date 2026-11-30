import AppKit
import CoreLocation
import Foundation
import UniformTypeIdentifiers

enum WorkspaceLayout: String, CaseIterable, Identifiable {
    case studio    // A · Studio Épuré (défaut)
    case workbench // B · Banc Complet
    case cinema    // C · Cinéma Express
    var id: String { rawValue }
}

enum InspectorTab: String, CaseIterable, Identifiable {
    case capture, batch, gif, exif
    var id: String { rawValue }
}

enum VideoSourceKind: String, CaseIterable, Identifiable {
    case finder, photos, http
    var id: String { rawValue }
}

enum ImageExportFormat: String, CaseIterable, Identifiable {
    case png = "PNG"
    case jpeg = "JPEG"
    case heif = "HEIF"
    case tiff = "TIFF"
    var id: String { rawValue }

    var fileExtension: String {
        switch self {
        case .png: return "png"
        case .jpeg: return "jpg"
        case .heif: return "heic"
        case .tiff: return "tiff"
        }
    }

    var utType: UTType {
        switch self {
        case .png: return .png
        case .jpeg: return .jpeg
        case .heif: return .heic
        case .tiff: return .tiff
        }
    }

    var supportsQuality: Bool {
        self == .jpeg || self == .heif
    }
}

enum UltraHDScale: Int, CaseIterable, Identifiable {
    case crisp1x = 1
    case uhd2x = 2
    case studio4x = 4
    var id: Int { rawValue }
}

enum AnimationExportKind: String, CaseIterable, Identifiable {
    case gif, mp4
    var id: String { rawValue }
}

struct VideoTransform: Equatable, Sendable {
    var rotationSteps: Int = 0 // multiples de 90° (0..3)
    var flipHorizontal: Bool = false
    var flipVertical: Bool = false

    var degrees: Int { ((rotationSteps % 4) + 4) % 4 * 90 }
    var isIdentity: Bool { degrees == 0 && !flipHorizontal && !flipVertical }

    mutating func rotateLeft() { rotationSteps = ((rotationSteps - 1) % 4 + 4) % 4 }
    mutating func rotateRight() { rotationSteps = (rotationSteps + 1) % 4 }
    mutating func reset() {
        rotationSteps = 0
        flipHorizontal = false
        flipVertical = false
    }
}

struct FrameMetadata: Sendable {
    var baseCreationDate: Date?
    var latitude: Double?
    var longitude: Double?
    var make: String?
    var model: String?

    func exifDateString(atOffsetSeconds offset: Double) -> String {
        let base = baseCreationDate ?? Date()
        let date = base.addingTimeInterval(offset)
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy:MM:dd HH:mm:ss"
        return f.string(from: date)
    }

    func iptcDateString(atOffsetSeconds offset: Double) -> String {
        let base = baseCreationDate ?? Date()
        let date = base.addingTimeInterval(offset)
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    var formattedLatitude: String? {
        guard let lat = latitude else { return nil }
        return Self.dmsString(lat, pos: "N", neg: "S")
    }

    var formattedLongitude: String? {
        guard let lon = longitude else { return nil }
        return Self.dmsString(lon, pos: "E", neg: "W")
    }

    private static func dmsString(_ val: Double, pos: String, neg: String) -> String {
        let dir = val >= 0 ? pos : neg
        let absVal = abs(val)
        let deg = Int(absVal)
        let minFull = (absVal - Double(deg)) * 60.0
        let min = Int(minFull)
        let sec = (minFull - Double(min)) * 60.0
        return String(format: "%d° %02d' %.1f\" %@", deg, min, sec, dir)
    }
}

struct VideoItem: Identifiable, Hashable {
    let id: UUID
    let title: String
    let url: URL?
    let sourceKind: VideoSourceKind
    let width: Int
    let height: Int
    let fps: Double
    let durationSeconds: Double
    let codec: String
    let phAssetLocalId: String?

    init(
        id: UUID = UUID(),
        title: String,
        url: URL?,
        sourceKind: VideoSourceKind,
        width: Int,
        height: Int,
        fps: Double,
        durationSeconds: Double,
        codec: String = "HEVC",
        phAssetLocalId: String? = nil
    ) {
        self.id = id
        self.title = title
        self.url = url
        self.sourceKind = sourceKind
        self.width = width
        self.height = height
        self.fps = fps
        self.durationSeconds = durationSeconds
        self.codec = codec
        self.phAssetLocalId = phAssetLocalId
    }

    var resolutionLabel: String { "\(width)×\(height)" }
    var fpsLabel: String { String(format: "%.0f fps", max(1, fps)) }
    var durationLabel: String { TimecodeFormatter.short(durationSeconds) }
}

struct CapturedFrame: Identifiable {
    let id = UUID()
    let fileURL: URL
    let thumbnail: NSImage
    let timecode: String
    let format: ImageExportFormat
    let width: Int
    let height: Int
    let enhanced: Bool
}

enum TimecodeFormatter {
    static func full(_ seconds: Double) -> String {
        let clamped = max(0, seconds)
        let totalMs = Int((clamped * 1000).rounded())
        let h = totalMs / 3_600_000
        let m = (totalMs % 3_600_000) / 60_000
        let s = (totalMs % 60_000) / 1000
        let ms = totalMs % 1000
        if h > 0 {
            return String(format: "%02d:%02d:%02d.%03d", h, m, s, ms)
        }
        return String(format: "%02d:%02d.%03d", m, s, ms)
    }

    static func short(_ seconds: Double) -> String {
        let clamped = max(0, seconds)
        let total = Int(clamped.rounded())
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        if h > 0 {
            return String(format: "%02d:%02d:%02d", h, m, s)
        }
        return String(format: "%02d:%02d", m, s)
    }
}
