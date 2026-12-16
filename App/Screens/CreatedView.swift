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
                CadenceHeader(cadence: model.plan.cadence)
                RulerTicks(progress: 1)
                    .frame(height: 60)
                    .padding(.top, 12)
                VStack(alignment: .leading, spacing: 8) {
                    Text("\(playlist.name) is in Apple Music")
                        .strideStyle(.title)
                        .accessibilityAddTraits(.isHeader)
                    Text(model.playlist?.summary ?? "")
                        .strideStyle(.body)
                        .foregroundStyle(.inkSecondary)
                }
                .padding(.top, 28)
            }
        } actions: {
            Button("Open in Music") { openURL(playlist.url ?? URL(string: "music://")!) }
                .buttonStyle(PrimaryButtonStyle())
            Button("Plan another run", action: model.startOver)
                .buttonStyle(SecondaryButtonStyle())
        }
    }
}
