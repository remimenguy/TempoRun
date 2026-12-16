import SwiftUI

/// The text styles of the Stride design. Every style scales with the runner's text size setting.
enum StrideStyle {
    case wordmark, title, figure
    case body, strong, caption, chip, button

    private var size: CGFloat {
        switch self {
        case .wordmark: 20
        case .title: 40
        case .figure: 26
        case .body, .strong: 17
        case .caption: 15
        case .chip: 16
        case .button: 19
        }
    }

    private var reference: UIFont.TextStyle {
        switch self {
        case .title: .largeTitle
        case .figure: .title2
        case .wordmark, .button: .title3
        case .body, .strong, .chip: .body
        case .caption: .subheadline
        }
    }

    func font(for traits: UITraitCollection) -> Font {
        let size = UIFontMetrics(forTextStyle: reference).scaledValue(for: size, compatibleWith: traits)
        let font = switch self {
        case .wordmark: UIFont.anybody(size: size, weight: 750, width: 100)
        case .title: UIFont.anybody(size: size, weight: 800, width: 84)
        case .figure: UIFont.anybody(size: size, weight: 750, width: 72)
        case .body, .caption: UIFont.instrumentSans(size: size, weight: 400)
        case .chip: UIFont.instrumentSans(size: size, weight: 550)
        case .strong: UIFont.instrumentSans(size: size, weight: 650)
        case .button: UIFont.instrumentSans(size: size, weight: 700)
        }
        return Font(font)
    }
}

extension View {
    func strideStyle(_ style: StrideStyle) -> some View {
        modifier(StrideTextModifier(style: style))
    }
}

private struct StrideTextModifier: ViewModifier {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let style: StrideStyle

    func body(content: Content) -> some View {
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(dynamicTypeSize))
        content.font(style.font(for: traits))
    }
}

extension UIFont {
    /// Anybody, the display face. Its width axis runs from 50 to 150.
    static func anybody(size: CGFloat, weight: CGFloat, width: CGFloat) -> UIFont {
        variable("Anybody", size: size, axes: [.weight: weight, .width: width])
    }

    /// Instrument Sans, the text face.
    static func instrumentSans(size: CGFloat, weight: CGFloat) -> UIFont {
        variable("Instrument Sans", size: size, axes: [.weight: weight])
    }

    private enum Axis: Int {
        case weight = 0x7767_6874 // "wght"
        case width = 0x7764_7468 // "wdth"
    }

    private static func variable(_ family: String, size: CGFloat, axes: [Axis: CGFloat]) -> UIFont {
        let variations = Dictionary(uniqueKeysWithValues: axes.map { ($0.key.rawValue, $0.value) })
        let descriptor = UIFontDescriptor(fontAttributes: [
            .family: family,
            UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): variations
        ])
        return UIFont(descriptor: descriptor, size: size)
    }
}
