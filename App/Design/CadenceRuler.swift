import SwiftUI
import TempoRunKit

/// A ruler the runner drags along to set the cadence.
struct CadenceRuler: View {
    @Binding var cadence: Cadence

    private static let markerWidth: CGFloat = 6

    var body: some View {
        GeometryReader { geometry in
            let travel = geometry.size.width - Self.markerWidth
            ZStack(alignment: .topLeading) {
                RulerTicks()
                Capsule()
                    .fill(.clementineMark)
                    .frame(width: Self.markerWidth)
                    .offset(x: position * travel)
            }
            .contentShape(.rect)
            .onTapGesture { setCadence(at: $0.x, travel: travel) }
            .gesture(HorizontalPan { setCadence(at: $0, travel: travel) })
        }
        .frame(height: 60)
        .sensoryFeedback(.selection, trigger: cadence)
        .accessibilityRepresentation {
            Slider(value: sliderValue, in: Double(Cadence.supported.lowerBound)...Double(Cadence.supported.upperBound), step: 1) {
                Text("Cadence")
            }
            .accessibilityValue("\(cadence.stepsPerMinute) steps per minute, \(cadence.effort.title)")
        }
    }

    private func setCadence(at x: CGFloat, travel: CGFloat) {
        let position = (x - Self.markerWidth / 2) / travel
        let range = Cadence.supported
        cadence = Cadence(range.lowerBound + Int((position * CGFloat(range.count - 1)).rounded()))
    }

    private var position: CGFloat {
        let range = Cadence.supported
        return CGFloat(cadence.stepsPerMinute - range.lowerBound) / CGFloat(range.count - 1)
    }

    private var sliderValue: Binding<Double> {
        Binding { Double(cadence.stepsPerMinute) } set: { cadence = Cadence(Int($0)) }
    }
}

/// A drag that only starts sideways, so the screen still scrolls when a swipe begins on the ruler.
private struct HorizontalPan: UIGestureRecognizerRepresentable {
    let onChange: (CGFloat) -> Void

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard let pan = recognizer as? UIPanGestureRecognizer else { return true }
            let velocity = pan.velocity(in: pan.view)
            return abs(velocity.x) > abs(velocity.y)
        }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.maximumNumberOfTouches = 1
        pan.delegate = context.coordinator
        return pan
    }

    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        guard recognizer.state == .began || recognizer.state == .changed else { return }
        onChange(context.converter.localLocation.x)
    }
}

/// The ruler's marks. With `progress` set, marks fill with colour from the left.
struct RulerTicks: View {
    var progress: Double = 0

    private static let count = 26

    var body: some View {
        Canvas { context, size in
            for index in 0..<Self.count {
                let isMajor = index.isMultiple(of: 5)
                let share = CGFloat(index) / CGFloat(Self.count - 1)
                let height = size.height * (isMajor ? 0.64 : 0.37)
                let isFilled = progress > 0 && share <= progress
                let width: CGFloat = isFilled ? 4 : 2
                let tick = CGRect(x: 3 + share * (size.width - 6) - width / 2, y: size.height - height, width: width, height: height)
                context.fill(Path(tick), with: .color(isFilled ? .clementineMark : .ink.opacity(isMajor ? 0.9 : 0.55)))
            }
        }
        .accessibilityHidden(true)
    }
}
