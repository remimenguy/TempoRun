import SwiftUI
import TempoRunKit

/// "TempoRun" with its pink full stop.
struct Wordmark: View {
    var body: some View {
        Text(AttributedString("TempoRun") + .pinkStop)
            .typeStyle(.wordmark)
            .accessibilityLabel("TempoRun")
    }
}

/// A screen title. Every title ends with a pink full stop.
struct Headline: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(AttributedString(text) + .pinkStop)
            .typeStyle(.title)
            .accessibilityAddTraits(.isHeader)
    }
}

private extension AttributedString {
    static var pinkStop: AttributedString {
        var stop = AttributedString(".")
        stop.foregroundColor = .appleMusicPink
        return stop
    }
}

/// The wordmark, with an optional companion on the right.
struct TopBar<Trailing: View>: View {
    @ViewBuilder var trailing: Trailing

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack { Wordmark(); Spacer(); trailing }
            VStack(alignment: .leading, spacing: 8) { Wordmark(); trailing }
        }
        .frame(maxWidth: .infinity, minHeight: 36, alignment: .leading)
    }
}

extension TopBar where Trailing == EmptyView {
    init() { trailing = EmptyView() }
}

/// Says up front that TempoRun works with Apple Music.
struct AppleMusicBadge: View {
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "music.note")
                .font(.footnote.weight(.bold))
                .foregroundStyle(.appleMusicPink)
            Text("Apple Music")
                .typeStyle(.badge)
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 32)
        .background(.card, in: .capsule)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Made for Apple Music")
    }
}

/// A large figure in the stopwatch face. It rolls to its new value.
struct BigFigure: View {
    let text: String
    let value: Double

    init(value: Int) {
        text = String(value)
        self.value = Double(value)
    }

    /// A duration read like a stopwatch: "18:42".
    init(duration: TimeInterval) {
        let seconds = Int(duration.rounded())
        text = "\(seconds / 60):" + String(format: "%02d", seconds % 60)
        value = duration
    }

    var body: some View {
        Text(verbatim: text)
            .typeStyle(.figure)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .contentTransition(.numericText(value: value))
            .animation(.snappy(duration: 0.25), value: value)
    }
}

/// A white card on the page.
struct CardBackground: ViewModifier {
    var padding: CGFloat = 20
    var radius: CGFloat = 24

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.card, in: .rect(cornerRadius: radius))
    }
}

extension View {
    func card(padding: CGFloat = 20, radius: CGFloat = 24) -> some View {
        modifier(CardBackground(padding: padding, radius: radius))
    }
}

/// Songs, length and cadence side by side, like the summary of a run.
struct RunStats: View {
    let songs: Int
    let minutes: Int
    let cadence: Int

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 16) {
                stat("Songs", songs, unit: nil)
                divider
                stat("Length", minutes, unit: "min")
                divider
                stat("Cadence", cadence, unit: "spm")
            }
            VStack(alignment: .leading, spacing: 12) {
                stat("Songs", songs, unit: nil)
                stat("Length", minutes, unit: "min")
                stat("Cadence", cadence, unit: "spm")
            }
        }
        .padding(.vertical, 16)
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.card, in: .rect(cornerRadius: 20))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(songs == 1 ? "1 song" : "\(songs) songs"), \(minutes) minutes, \(cadence) steps per minute")
    }

    private var divider: some View {
        Rectangle().fill(.line).frame(width: 1)
    }

    private func stat(_ label: String, _ value: Int, unit: String?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .typeStyle(.label)
                .foregroundStyle(.inkSecondary)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(verbatim: String(value)).typeStyle(.stat)
                if let unit {
                    Text(unit).typeStyle(.unit).foregroundStyle(.inkSecondary)
                }
            }
            .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// A small rounded label holding a figure.
struct Pill: View {
    let text: String

    var body: some View {
        Text(text)
            .typeStyle(.unit)
            .padding(.horizontal, 11)
            .frame(minHeight: 28)
            .background(.ground, in: .capsule)
    }
}

/// A song's cover, or a quiet stand-in while it loads or when there is none.
struct Artwork: View {
    let url: URL?

    var body: some View {
        Color.line
            .overlay {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    Image(systemName: "music.note")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.inkSecondary)
                }
            }
            .clipped()
    }
}

/// The playlist's cover, made from its first four songs like Apple Music does.
struct CoverMosaic: View {
    let songs: [MatchedSong]

    var body: some View {
        let urls = songs.prefix(4).map(\.track.artworkURL)
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 4), GridItem(.flexible(), spacing: 4)], spacing: 4) {
            ForEach(0..<4, id: \.self) { index in
                Artwork(url: index < urls.count ? urls[index] : nil)
                    .aspectRatio(1, contentMode: .fit)
            }
        }
        .clipShape(.rect(cornerRadius: 18))
        .accessibilityHidden(true)
    }
}
