import SwiftUI
import UIKit

/// Warm paper in light mode, deep navy in dark mode. Every colour used for text adapts to the appearance.
enum CatecismoTheme {
    static let canvas = adaptive(light: 0xF5F1E6, dark: 0x0C111D, highLight: 0xFFFFFF, highDark: 0x000000)
    static let paper = adaptive(light: 0xFFFDF8, dark: 0x171F2F, highLight: 0xFFFFFF, highDark: 0x0A0A0A)
    static let ink = adaptive(light: 0x182235, dark: 0xEDEAE0, highLight: 0x000000, highDark: 0xFFFFFF)
    static let muted = adaptive(light: 0x5A6477, dark: 0xA3ABBD, highLight: 0x2E3645, highDark: 0xD6DAE3)
    /// Foreground colour for links, icons and titles.
    static let accent = adaptive(light: 0x0C1E3A, dark: 0xE3BD72, highLight: 0x05122A, highDark: 0xF5D08A)
    /// Text and icons drawn on top of an accent fill.
    static let onAccent = adaptive(light: 0xFFFFFF, dark: 0x0C111D)
    /// Gold dark enough to be readable as small text on paper.
    static let goldText = adaptive(light: 0x87621C, dark: 0xE3BD72, highLight: 0x5E4210, highDark: 0xF5D08A)
    static let hairline = adaptive(light: 0xE4DDCB, dark: 0x28324A, highLight: 0x8A8370, highDark: 0x6B7590)

    /// Tint of a liturgical day. It only marks the day beside text, which is always drawn in `ink` or `muted`.
    static func liturgical(_ color: LiturgicalColor) -> Color {
        switch color {
        case .violet: return adaptive(light: 0x6B3FA0, dark: 0xB89CE6)
        case .white: return adaptive(light: 0xFFFFFF, dark: 0xEDEAE0)
        case .green: return adaptive(light: 0x2F7D4B, dark: 0x6FC48F)
        case .red: return adaptive(light: 0xB3261E, dark: 0xF07A70)
        case .rose: return adaptive(light: 0xC2578A, dark: 0xF2A0BE)
        }
    }

    // The hero surfaces stay navy and gold in both appearances.
    static let navy = Color(hex: 0x12294B)
    static let navyDeep = Color(hex: 0x060E1E)
    static let gold = Color(hex: 0xC89B4A)
    static let highlight = Color(hex: 0xC89B4A).opacity(0.18)

    static var heroGradient: LinearGradient {
        LinearGradient(colors: [navy, navyDeep], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    /// Serif display font that follows Dynamic Type; `size` picks the closest text style.
    static func display(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        let style: Font.TextStyle
        switch size {
        case 32...: style = .largeTitle
        case 27..<32: style = .title
        case 22..<27: style = .title2
        default: style = .title3
        }
        return .system(style, design: .serif).weight(weight)
    }

    private static func adaptive(light: UInt32, dark: UInt32) -> Color {
        adaptive(light: light, dark: dark, highLight: light, highDark: dark)
    }

    /// The high-contrast variants apply when Settings › Accessibility › Increase Contrast is on.
    private static func adaptive(light: UInt32, dark: UInt32, highLight: UInt32, highDark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            let isHigh = traits.accessibilityContrast == .high
            if traits.userInterfaceStyle == .dark {
                return UIColor(hex: isHigh ? highDark : dark)
            }
            return UIColor(hex: isHigh ? highLight : light)
        })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

extension Color {
    init(hex: UInt32) { self.init(uiColor: UIColor(hex: hex)) }
}

enum AppAppearance: String, CaseIterable, Identifiable {
    case system, light, dark

    static let preferenceKey = "catecismo.appearance"
    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    var title: LocalizedStringKey {
        switch self {
        case .system: return "Automático"
        case .light: return "Claro"
        case .dark: return "Escuro"
        }
    }
}

/// Text size used by the reader, on top of the system Dynamic Type setting.
enum ReaderTextSize: String, CaseIterable, Identifiable {
    case small, standard, large, extraLarge

    static let preferenceKey = "catecismo.reader.textSize"
    var id: String { rawValue }

    var font: Font {
        switch self {
        case .small: return .system(.callout, design: .serif)
        case .standard: return .system(.body, design: .serif)
        case .large: return .system(.title3, design: .serif)
        case .extraLarge: return .system(.title2, design: .serif)
        }
    }

    var title: LocalizedStringKey {
        switch self {
        case .small: return "Pequeno"
        case .standard: return "Padrão"
        case .large: return "Grande"
        case .extraLarge: return "Muito grande"
        }
    }
}

/// Space between lines of reader and prayer text.
enum ReaderLineSpacing: String, CaseIterable, Identifiable {
    case compact, standard, relaxed

    static let preferenceKey = "catecismo.reader.lineSpacing"
    var id: String { rawValue }

    /// Passed to `lineSpacing(_:)`, in points.
    var points: CGFloat {
        switch self {
        case .compact: return 4
        case .standard: return 7
        case .relaxed: return 12
        }
    }

    var title: LocalizedStringKey {
        switch self {
        case .compact: return "Compacto"
        case .standard: return "Padrão"
        case .relaxed: return "Amplo"
        }
    }
}

/// Extra tracking between letters, which helps readers with dyslexia.
enum ReaderLetterSpacing: String, CaseIterable, Identifiable {
    case standard, wide, wider

    static let preferenceKey = "catecismo.reader.letterSpacing"
    var id: String { rawValue }

    /// Passed to `tracking(_:)`, in points.
    var tracking: CGFloat {
        switch self {
        case .standard: return 0
        case .wide: return 0.6
        case .wider: return 1.2
        }
    }

    var title: LocalizedStringKey {
        switch self {
        case .standard: return "Padrão"
        case .wide: return "Ampliado"
        case .wider: return "Muito ampliado"
        }
    }
}

/// Width of the reading column; wider margins mean a narrower column.
enum ReaderMargins: String, CaseIterable, Identifiable {
    case narrow, standard, wide

    static let preferenceKey = "catecismo.reader.margins"
    var id: String { rawValue }

    /// Largest width of the reading column on big screens.
    var maxWidth: CGFloat {
        switch self {
        case .narrow: return 900
        case .standard: return 780
        case .wide: return 640
        }
    }

    /// Side inset of the reading column; `regular` is the wide size class (iPad).
    func horizontalPadding(regular: Bool) -> CGFloat {
        switch self {
        case .narrow: return regular ? 16 : 8
        case .standard: return regular ? 28 : 16
        case .wide: return regular ? 56 : 28
        }
    }

    var title: LocalizedStringKey {
        switch self {
        case .narrow: return "Estreitas"
        case .standard: return "Padrão"
        case .wide: return "Largas"
        }
    }
}
