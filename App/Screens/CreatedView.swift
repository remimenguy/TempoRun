import SwiftUI
import TempoRunKit

/// Confirms the playlist and leads to the Music app.
struct CreatedView: View {
    let model: RunModel
    let playlist: CreatedPlaylist
    @Environment(\.openURL) private var openURL

    var body: some View {
        ActionScreen {
            VStack(alignment: .leading, spacing: 0) {
                TopBar()
                Headline("In Apple Music")
                    .accessibilityLabel("\(playlist.name) is in Apple Music")
                    .padding(.top, 20)
                Text("Saved in your library, ready for your run.")
                    .typeStyle(.body)
                    .foregroundStyle(.inkSecondary)
                    .padding(.top, 6)
                cover.padding(.top, 18)
            }
        } actions: {
            Button {
                openURL(playlist.url ?? URL(string: "music://")!)
            } label: {
                Label("Open in Apple Music", systemImage: "music.note")
            }
            .buttonStyle(PrimaryButtonStyle())
            Button("Plan another run", action: model.startOver)
                .buttonStyle(SecondaryButtonStyle())
        }
    }

    private var cover: some View {
        VStack(alignment: .leading, spacing: 0) {
            CoverMosaic(songs: model.playlist?.songs ?? [])
            Text(playlist.name)
                .typeStyle(.cardTitle)
                .padding(.top, 16)
            FlowLayout(spacing: 6) {
                Pill(text: playlist.songCount == 1 ? "1 song" : "\(playlist.songCount) songs")
                if let minutes = model.playlist?.minutes {
                    Pill(text: "\(minutes) min")
                }
                Pill(text: "\(model.plan.cadence.stepsPerMinute) spm")
            }
            .padding(.top, 10)
        }
        .card(radius: 28)
        .accessibilityElement(children: .combine)
    }
}
