import SwiftUI
import UIKit

/// Warm paper in light mode, deep navy in dark mode. Every colour used for text adapts to the appearance.
enum CatecismoTheme {
    static let canvas = adaptive(light: 0xF5F1E6, dark: 0x0C111D)
    static let paper = adaptive(light: 0xFFFDF8, dark: 0x171F2F)
    static let ink = adaptive(light: 0x182235, dark: 0xEDEAE0)
    static let muted = adaptive(light: 0x5A6477, dark: 0xA3ABBD)
    /// Foreground colour for links, icons and titles.
    static let accent = adaptive(light: 0x0C1E3A, dark: 0xE3BD72)
    /// Text and icons drawn on top of an accent fill.
    static let onAccent = adaptive(light: 0xFFFFFF, dark: 0x0C111D)
    /// Gold dark enough to be readable as small text on paper.
    static let goldText = adaptive(light: 0x87621C, dark: 0xE3BD72)
    static let hairline = adaptive(light: 0xE4DDCB, dark: 0x28324A)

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
        Color(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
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
