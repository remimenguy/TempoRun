import AppIntents
import SwiftUI
import WidgetKit

@main
struct TempoRunWidgets: WidgetBundle {
    var body: some Widget {
        NewPlaylistWidget()
    }
}

/// One tap starts a playlist at the widget's cadence and length. Runners can keep one widget per
/// kind of run, each with its own settings.
struct NewPlaylistWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "NewPlaylist", intent: RunSettingsIntent.self, provider: RunSettingsProvider()) { entry in
            NewPlaylistWidgetView(entry: entry)
                .containerBackground(.ground, for: .widget)
                .widgetURL(entry.link.url)
        }
        .configurationDisplayName("New playlist")
        .description("Start an Apple Music playlist at your running cadence in one tap.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}

/// What the runner sets when editing the widget.
struct RunSettingsIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Run"
    static let description = IntentDescription("The cadence and length of the playlists this widget starts.")

    // The same ranges as the app: 140 to 190 steps per minute, 15 to 180 minutes.
    @Parameter(title: "Cadence (steps per minute)", default: 165, inclusiveRange: (140, 190))
    var cadence: Int

    @Parameter(title: "Length (minutes)", default: 35, inclusiveRange: (15, 180))
    var minutes: Int
}

struct RunSettingsEntry: TimelineEntry {
    let date = Date.now
    let cadence: Int
    let minutes: Int

    var link: NewPlaylistLink { NewPlaylistLink(cadence: cadence, minutes: minutes) }

    /// Where the cadence sits on the ruler, from 0 (140) to 1 (190).
    var share: Double { Double(min(max(cadence, 140), 190) - 140) / 50 }
}

struct RunSettingsProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> RunSettingsEntry {
        RunSettingsEntry(cadence: 165, minutes: 35)
    }

    func snapshot(for configuration: RunSettingsIntent, in context: Context) async -> RunSettingsEntry {
        RunSettingsEntry(cadence: configuration.cadence, minutes: configuration.minutes)
    }

    // The widget only shows its own settings, so it never needs refreshing.
    func timeline(for configuration: RunSettingsIntent, in context: Context) async -> Timeline<RunSettingsEntry> {
        Timeline(entries: [await snapshot(for: configuration, in: context)], policy: .never)
    }
}

struct NewPlaylistWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: RunSettingsEntry

    var body: some View {
        switch family {
        case .accessoryCircular: circular
        case .accessoryRectangular: rectangular
        case .systemMedium: medium
        default: small
        }
    }

    // MARK: Home Screen

    private var small: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                WidgetWordmark()
                Spacer(minLength: 4)
                PlayBadge()
            }
            Spacer(minLength: 6)
            CadenceFigure(cadence: entry.cadence, size: 46)
            MiniRuler(share: entry.share)
                .frame(height: 16)
                .padding(.top, 6)
            Text(verbatim: "\(entry.minutes) min")
                .font(Font(UIFont.dmMono(size: 13)))
                .foregroundStyle(.inkSecondary)
                .padding(.top, 6)
        }
        .foregroundStyle(.ink)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var medium: some View {
        HStack(alignment: .bottom, spacing: 16) {
            VStack(alignment: .leading, spacing: 0) {
                WidgetWordmark()
                Spacer(minLength: 6)
                CadenceFigure(cadence: entry.cadence, size: 50)
                MiniRuler(share: entry.share)
                    .frame(height: 18)
                    .padding(.top, 6)
            }
            VStack(alignment: .leading, spacing: 0) {
                Text("Length")
                    .font(.footnote)
                    .foregroundStyle(.inkSecondary)
                Text(verbatim: "\(entry.minutes) min")
                    .font(Font(UIFont.dmMono(size: 22)))
                    .tracking(-0.9)
                Spacer(minLength: 8)
                Label("New playlist", systemImage: "music.note")
                    .labelStyle(.titleAndIcon)
                    .font(Font(UIFont.sora(size: 14, weight: 600)))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 40)
                    .background(.appleMusicPink, in: .capsule)
            }
            .frame(width: 132)
        }
        .foregroundStyle(.ink)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    // MARK: Lock Screen

    private var circular: some View {
        Gauge(value: Double(entry.cadence), in: 140...190) {
            Text("spm")
        } currentValueLabel: {
            Text(verbatim: "\(entry.cadence)")
        }
        .gaugeStyle(.accessoryCircular)
        .widgetAccentable()
        .accessibilityLabel(accessibilityText)
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(verbatim: "TempoRun")
                .font(.headline)
                .widgetAccentable()
            Text(verbatim: "\(entry.cadence) spm · \(entry.minutes) min")
                .font(.body.monospacedDigit())
            Text("New playlist")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: Text {
        Text("New playlist, \(entry.cadence) steps per minute, \(entry.minutes) minutes")
    }
}

/// "TempoRun." with the pink full stop, like the app's wordmark.
private struct WidgetWordmark: View {
    var body: some View {
        Text(mark)
            .font(Font(UIFont.sora(size: 15, weight: 600)))
            .tracking(-0.3)
            .lineLimit(1)
    }

    private var mark: AttributedString {
        var stop = AttributedString(".")
        stop.foregroundColor = .appleMusicPink
        return AttributedString("TempoRun") + stop
    }
}

/// A pink round button that says the widget starts something.
private struct PlayBadge: View {
    var body: some View {
        Image(systemName: "music.note")
            .font(.system(size: 13, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 28, height: 28)
            .background(.appleMusicPink, in: .circle)
    }
}

/// The cadence in DM Mono, with its unit, like the planning screen.
private struct CadenceFigure: View {
    let cadence: Int
    let size: CGFloat

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(verbatim: "\(cadence)")
                .font(Font(UIFont.dmMono(size: size)))
                .tracking(-0.06 * size)
            Text(verbatim: "spm")
                .font(Font(UIFont.dmMono(size: 12)))
                .foregroundStyle(.inkSecondary)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
    }
}

/// The planning screen's ruler in miniature: ticks from 140 to 190, the cadence in pink.
private struct MiniRuler: View {
    let share: Double

    private static let count = 21

    var body: some View {
        Canvas { context, size in
            for index in 0..<Self.count {
                let isMajor = index.isMultiple(of: 5)
                let x = 1.5 + CGFloat(index) / CGFloat(Self.count - 1) * (size.width - 3)
                let height = size.height * (isMajor ? 0.7 : 0.42)
                let tick = CGRect(x: x - 1, y: size.height - height, width: 2, height: height)
                context.fill(Path(roundedRect: tick, cornerRadius: 1), with: .color(.ink.opacity(isMajor ? 0.85 : 0.35)))
            }
            let markerX = 2 + share * (size.width - 4)
            let marker = CGRect(x: markerX - 2, y: 0, width: 4, height: size.height)
            context.fill(Path(roundedRect: marker, cornerRadius: 2), with: .color(.appleMusicPink))
        }
        .accessibilityHidden(true)
    }
}
