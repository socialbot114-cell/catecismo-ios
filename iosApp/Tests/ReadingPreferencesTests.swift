import SwiftUI
import UIKit
import XCTest
@testable import Catecismo

final class ReadingPreferencesTests: XCTestCase {
    private let surfaces: [(name: String, color: Color)] = [
        ("paper", CatecismoTheme.paper),
        ("canvas", CatecismoTheme.canvas),
    ]
    private let textColors: [(name: String, color: Color)] = [
        ("ink", CatecismoTheme.ink),
        ("muted", CatecismoTheme.muted),
        ("goldText", CatecismoTheme.goldText),
    ]

    private func traitCollection(_ style: UIUserInterfaceStyle, _ contrast: UIAccessibilityContrast) -> UITraitCollection {
        UITraitCollection(traitsFrom: [
            UITraitCollection(userInterfaceStyle: style),
            UITraitCollection(accessibilityContrast: contrast),
        ])
    }

    private var appearances: [(name: String, traits: UITraitCollection)] {
        [
            ("light", traitCollection(.light, .normal)),
            ("dark", traitCollection(.dark, .normal)),
            ("light high contrast", traitCollection(.light, .high)),
            ("dark high contrast", traitCollection(.dark, .high)),
        ]
    }

    private func relativeLuminance(_ color: UIColor) -> Double {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        func linear(_ channel: CGFloat) -> Double {
            let value = Double(channel)
            return value <= 0.03928 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    /// WCAG 2.x contrast ratio, with the colours resolved for the given traits.
    private func contrastRatio(_ text: Color, on background: Color, _ traits: UITraitCollection) -> Double {
        let first = relativeLuminance(UIColor(text).resolvedColor(with: traits))
        let second = relativeLuminance(UIColor(background).resolvedColor(with: traits))
        return (max(first, second) + 0.05) / (min(first, second) + 0.05)
    }

    // MARK: - Contrast

    func testTextMeetsAAInEveryAppearance() {
        for appearance in appearances {
            for surface in surfaces {
                for text in textColors {
                    let ratio = contrastRatio(text.color, on: surface.color, appearance.traits)
                    XCTAssertGreaterThanOrEqual(ratio, 4.5, "\(text.name) on \(surface.name), \(appearance.name)")
                }
            }
        }
    }

    func testHighContrastInkMeetsAAAOnPaper() {
        for style in [UIUserInterfaceStyle.light, .dark] {
            let ratio = contrastRatio(CatecismoTheme.ink, on: CatecismoTheme.paper, traitCollection(style, .high))
            XCTAssertGreaterThanOrEqual(ratio, 7, "ink on paper, style \(style.rawValue)")
        }
    }

    func testIncreaseContrastStrengthensText() {
        for style in [UIUserInterfaceStyle.light, .dark] {
            for surface in surfaces {
                for text in textColors {
                    let normal = contrastRatio(text.color, on: surface.color, traitCollection(style, .normal))
                    let high = contrastRatio(text.color, on: surface.color, traitCollection(style, .high))
                    XCTAssertGreaterThan(high, normal, "\(text.name) on \(surface.name), style \(style.rawValue)")
                }
            }
        }
    }

    // MARK: - Reader preferences

    func testUnknownStoredValuesFallBackToStandard() {
        XCTAssertNil(ReaderLineSpacing(rawValue: "huge"))
        XCTAssertNil(ReaderLetterSpacing(rawValue: "huge"))
        XCTAssertNil(ReaderMargins(rawValue: "huge"))
        XCTAssertEqual(ReaderLineSpacing(rawValue: "huge") ?? .standard, .standard)
        XCTAssertEqual(ReaderLetterSpacing(rawValue: "huge") ?? .standard, .standard)
        XCTAssertEqual(ReaderMargins(rawValue: "huge") ?? .standard, .standard)
    }

    func testPreferenceKeysAreStable() {
        XCTAssertEqual(ReaderLineSpacing.preferenceKey, "catecismo.reader.lineSpacing")
        XCTAssertEqual(ReaderLetterSpacing.preferenceKey, "catecismo.reader.letterSpacing")
        XCTAssertEqual(ReaderMargins.preferenceKey, "catecismo.reader.margins")
    }

    func testLineSpacingIncreasesWithEachStep() {
        let points = ReaderLineSpacing.allCases.map(\.points)
        XCTAssertEqual(points, [4, 7, 12])
        XCTAssertTrue(zip(points, points.dropFirst()).allSatisfy { $0 < $1 })
    }

    func testLetterSpacingIncreasesWithEachStep() {
        let tracking = ReaderLetterSpacing.allCases.map(\.tracking)
        XCTAssertEqual(tracking, [0, 0.6, 1.2])
        XCTAssertTrue(zip(tracking, tracking.dropFirst()).allSatisfy { $0 < $1 })
    }

    func testWiderMarginsNarrowTheColumnAndIndentMore() {
        XCTAssertEqual(ReaderMargins.allCases.map(\.maxWidth), [900, 780, 640])
        XCTAssertEqual(ReaderMargins.allCases.map { $0.horizontalPadding(regular: true) }, [16, 28, 56])
        XCTAssertEqual(ReaderMargins.allCases.map { $0.horizontalPadding(regular: false) }, [8, 16, 28])
    }

    /// The standard options are the layout the reader had before these settings existed.
    func testStandardOptionsKeepTheOriginalLayout() {
        XCTAssertEqual(ReaderLineSpacing.standard.points, 7)
        XCTAssertEqual(ReaderLetterSpacing.standard.tracking, 0)
        XCTAssertEqual(ReaderMargins.standard.maxWidth, 780)
        XCTAssertEqual(ReaderMargins.standard.horizontalPadding(regular: true), 28)
        XCTAssertEqual(ReaderMargins.standard.horizontalPadding(regular: false), 16)
    }
}
