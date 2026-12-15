import AppKit
import SwiftUI

/// Design « Flat Mat » : arrondis 8 px, clair sable de Socle (`0xECE3D0`), sombre mat (`0x131316`).
enum SandFlatTheme {
    private static func dynNS(_ light: UInt32, _ dark: UInt32) -> NSColor {
        NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            let hex = isDark ? dark : light
            return NSColor(
                srgbRed: CGFloat((hex >> 16) & 255) / 255,
                green: CGFloat((hex >> 8) & 255) / 255,
                blue: CGFloat(hex & 255) / 255,
                alpha: 1.0
            )
        }
    }

    private static func dyn(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(nsColor: dynNS(light, dark))
    }

    static let bgNS             = dynNS(0xECE3D0, 0x131316)
    static let windowBackground = Color(nsColor: bgNS)
    static let sidebarSurface   = dyn(0xF7F1E3, 0x1C1C20)
    /// Barre du haut : surface claire du sable ; le sombre garde le fond.
    static let chrome           = dyn(0xF7F1E3, 0x131316)
    static let panelSurface     = dyn(0xF7F1E3, 0x232327)
    static let subSurface       = dyn(0xE1D6BD, 0x2C2C31)
    static let inputSurface     = dyn(0xE1D6BD, 0x1A1A1E)
    static let rowSelected      = dyn(0xDBCDAE, 0x33333A)
    static let mediaSurface     = dyn(0x141210, 0x0B0B0D)

    static let border           = dyn(0xD6C9AB, 0x303035)
    static let borderStrong     = dyn(0xC0B08C, 0x45454C)

    static let textPrimaryNS    = dynNS(0x2B2619, 0xE4E4E8)
    static let textPrimary      = Color(nsColor: textPrimaryNS)
    static let textSecondary    = dyn(0x5C533D, 0x98989F)
    static let textMuted        = dyn(0x6E644D, 0x6C6C73)

    /// Lettre « m » du nom : couleur de la marque.
    static let brandNS          = dynNS(0xD9622B, 0xF08A52)
    static let brand            = Color(nsColor: brandNS)
    /// Accent commun à mTRIM, mSOUND, mSLICE et mSNAP : l'ambre du fond des icônes. Sombre : #E8A257 (8,6:1 sur le fond, libellé encre 8,4:1) ; clair : #8A5316 (5,6:1 sur la carte, libellé blanc 6,3:1).
    static let accentNS         = dynNS(0x8A5316, 0xE8A257)
    static let accent           = Color(nsColor: accentNS)
    static let accentAction     = dyn(0x8A5316, 0xE8A257)
    static let onAccentAction   = dyn(0xFFFFFF, 0x1C1408)
    static let accentSoft       = dyn(0xE1D6BD, 0x33261E)

    // Carte Ultra HD pastel sans contour avec fort contraste
    static let uhdSurface       = dyn(0xEFE7D3, 0x2D2421)
    static let uhdTitle         = dyn(0x035A87, 0xF5AC82)
    static let uhdLabel         = dyn(0x5C533D, 0xDBC4B8)
    static let uhdValue         = dyn(0x2B2619, 0xFFFFFF)
    static let uhdPillBg        = dyn(0xE1D6BD, 0x3E302B)
    static let uhdPillFg        = dyn(0x2B2619, 0xF2E4DC)
    static let uhdAccent        = dyn(0x0369A1, 0xF08A52)
    static let uhdOnAccent      = dyn(0xFFFFFF, 0x1B110B)
    static let uhdToggleOff     = dyn(0xD3C5A4, 0x42332E)

    static let success          = dyn(0x276038, 0x30D158)
    static let warning          = dyn(0x764B06, 0xFF9F0A)
    static let danger           = dyn(0x9E2C1B, 0xFF453A)

    static let cornerRadius: CGFloat = 8
}

enum AppAppearance: String, CaseIterable, Identifiable {
    case auto, light, dark
    var id: String { rawValue }

    @MainActor
    func apply() {
        switch self {
        case .auto: NSApp.appearance = nil
        case .light: NSApp.appearance = NSAppearance(named: .aqua)
        case .dark: NSApp.appearance = NSAppearance(named: .darkAqua)
        }
    }
}

struct BrandWordmark: View {
    var size: CGFloat = 15

    var body: some View {
        (Text("m").foregroundStyle(SandFlatTheme.brand) + Text("SNAP").foregroundStyle(SandFlatTheme.textPrimary))
            .font(.system(size: size, weight: .bold))
    }
}

/// Icône vectorielle monochrome (SF Symbol) strictement sans couleur superflue.
struct MonoIcon: View {
    let name: String
    var size: CGFloat = 13
    var weight: Font.Weight = .medium

    var body: some View {
        Image(systemName: name)
            .font(.system(size: size, weight: weight))
            .symbolRenderingMode(.monochrome)
    }
}

struct FlatMatCard<Content: View>: View {
    var background: Color = SandFlatTheme.panelSurface
    var padding: CGFloat = 11
    var spacing: CGFloat = 8
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: spacing) {
            content()
        }
        .padding(padding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(background, in: RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous))
    }
}

struct FlatMatSectionHeader: View {
    let title: String
    var color: Color = SandFlatTheme.textSecondary

    var body: some View {
        Text(title.uppercased())
            .font(.system(size: 10.5, weight: .bold))
            .tracking(0.45)
            .foregroundStyle(color)
            .lineLimit(1)
            .truncationMode(.tail)
    }
}

struct FlatMatButtonStyle: ButtonStyle {
    enum Kind { case normal, subtle, primary, snap, uhd }
    var kind: Kind = .normal
    var height: CGFloat = 30
    var horizontalPadding: CGFloat = 11

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: kind == .primary || kind == .snap ? .semibold : .medium))
            .lineLimit(1)
            .padding(.horizontal, horizontalPadding)
            .frame(height: height)
            .foregroundStyle(foreground)
            .background(
                background.opacity(configuration.isPressed ? 0.82 : 1.0),
                in: RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous)
            )
    }

    private var foreground: Color {
        switch kind {
        case .normal, .subtle: return SandFlatTheme.textPrimary
        case .primary: return SandFlatTheme.onAccentAction
        case .snap: return SandFlatTheme.onAccentAction
        case .uhd: return SandFlatTheme.uhdOnAccent
        }
    }

    private var background: Color {
        switch kind {
        case .normal: return SandFlatTheme.panelSurface
        case .subtle: return SandFlatTheme.subSurface
        case .primary: return SandFlatTheme.accentAction
        case .snap: return SandFlatTheme.accent
        case .uhd: return SandFlatTheme.uhdAccent
        }
    }
}

struct FlatMatSwitchStyle: ToggleStyle {
    var offColor: Color = SandFlatTheme.subSurface
    var onColor: Color = SandFlatTheme.accent

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) {
            configuration.label
            Spacer(minLength: 4)
            RoundedRectangle(cornerRadius: SandFlatTheme.cornerRadius, style: .continuous)
                .fill(configuration.isOn ? onColor : offColor)
                .frame(width: 34, height: 20)
                .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(configuration.isOn ? Color.white : SandFlatTheme.textSecondary)
                        .frame(width: 14, height: 14)
                        .padding(3)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    withAnimation(.easeOut(duration: 0.14)) {
                        configuration.isOn.toggle()
                    }
                }
        }
    }
}
