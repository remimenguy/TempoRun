import SwiftUI

/// The text styles of the Lap design. Every style scales with the runner's text size setting.
enum TypeStyle {
    /// Sora: the wordmark, titles and buttons.
    case wordmark, title, name, cardTitle, button
    /// DM Mono: every figure, like a stopwatch.
    case figure, stat, value, unit
    /// SF Pro: running text.
    case body, callout, strong, songTitle, caption, label, badge

    private var size: CGFloat {
        switch self {
        case .wordmark: 20
        case .title: 34
        case .name: 30
        case .cardTitle: 22
        case .button: 19
        case .figure: 80
        case .stat: 24
        case .value: 17
        case .unit, .label, .badge: 13
        case .body, .callout: 15
        case .strong: 17
        case .songTitle: 16
        case .caption: 14
        }
    }

    /// How tightly the letters sit, as a share of the size.
    private var tracking: CGFloat {
        switch self {
        case .wordmark: -0.02
        case .title: -0.03
        case .name: -0.027
        case .cardTitle: -0.023
        case .button: -0.01
        case .figure: -0.06
        case .stat: -0.04
        default: 0
        }
    }

    private var reference: UIFont.TextStyle {
        switch self {
        case .title, .figure: .largeTitle
        case .name: .title1
        case .cardTitle, .stat: .title2
        case .wordmark, .button: .title3
        case .strong, .value: .body
        case .songTitle: .callout
        case .body, .callout, .caption: .subheadline
        case .unit, .label, .badge: .footnote
        }
    }

    private func font(size: CGFloat) -> UIFont {
        switch self {
        case .wordmark, .title, .name, .cardTitle, .button: .sora(size: size, weight: 600)
        case .figure, .stat, .value, .unit: .dmMono(size: size)
        case .body, .caption, .label: .systemFont(ofSize: size, weight: .regular)
        case .callout, .strong, .songTitle, .badge: .systemFont(ofSize: size, weight: .semibold)
        }
    }

    fileprivate func resolved(for dynamicTypeSize: DynamicTypeSize) -> (font: Font, tracking: CGFloat) {
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(dynamicTypeSize))
        let scaled = UIFontMetrics(forTextStyle: reference).scaledValue(for: size, compatibleWith: traits)
        return (Font(font(size: scaled)), scaled * tracking)
    }
}

extension View {
    func typeStyle(_ style: TypeStyle) -> some View {
        modifier(TypeStyleModifier(style: style))
    }
}

private struct TypeStyleModifier: ViewModifier {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let style: TypeStyle

    func body(content: Content) -> some View {
        let resolved = style.resolved(for: dynamicTypeSize)
        content.font(resolved.font).tracking(resolved.tracking)
    }
}

extension UIFont {
    /// Sora, the display face. Its weight axis runs from 100 to 800.
    static func sora(size: CGFloat, weight: CGFloat) -> UIFont {
        let descriptor = UIFontDescriptor(fontAttributes: [
            .family: "Sora",
            UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): [0x7767_6874: weight] // "wght"
        ])
        return UIFont(descriptor: descriptor, size: size)
    }

    /// DM Mono Medium, for figures.
    static func dmMono(size: CGFloat) -> UIFont {
        UIFont(name: "DMMono-Medium", size: size) ?? .monospacedDigitSystemFont(ofSize: size, weight: .medium)
    }
}
