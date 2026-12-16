import SwiftUI
import TempoRunKit

/// The cadence in very large type. The figure narrows as the cadence rises.
struct CadenceFigure: View {
    let cadence: Cadence

    var body: some View {
        StretchedNumber(number: cadence.stepsPerMinute, width: Self.width(for: cadence))
            .animation(.snappy(duration: 0.25), value: cadence)
            .accessibilityHidden(true)
    }

    /// From width 88 at the slowest cadence to 58 at the fastest.
    private static func width(for cadence: Cadence) -> CGFloat {
        let range = Cadence.supported
        let position = CGFloat(cadence.stepsPerMinute - range.lowerBound) / CGFloat(range.count - 1)
        return 88 - position * 30
    }
}

private struct StretchedNumber: View, Animatable {
    let number: Int
    var width: CGFloat

    nonisolated var animatableData: CGFloat {
        get { width }
        set { width = newValue }
    }

    private static let size: CGFloat = 206
    private static let tracking = size * 0.012

    @State private var availableWidth: CGFloat = .infinity

    var body: some View {
        let font = UIFont.anybody(size: Self.size, weight: 800, width: width)
        // Text reserves room above and below the digits. Trim the frame to the digits
        // themselves so spacing around the figure matches the design.
        let lineCentre = (font.ascender - font.descender) / 2
        let digitCentre = font.ascender - font.capHeight / 2
        let text = String(number)
        let naturalWidth = (text as NSString).size(withAttributes: [.font: font, .kern: Self.tracking]).width
        Text(verbatim: text)
            .font(Font(font))
            .tracking(Self.tracking)
            .lineLimit(1)
            .fixedSize()
            .offset(y: lineCentre - digitCentre)
            .frame(height: font.capHeight)
            // The widest figures don't fit on narrow iPhones.
            .scaleEffect(min(1, availableWidth / naturalWidth), anchor: .leading)
            .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: CGFloat.self, of: \.size.width) { availableWidth = $0 }
    }
}
