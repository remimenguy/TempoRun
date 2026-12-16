import SwiftUI
import TempoRunKit

/// Lets the runner listen to the songs, remove some, and create the playlist.
struct ReviewView: View {
    @Bindable var model: RunModel

    private var isCreating: Bool { model.phase == .creating }

    var body: some View {
        List {
            header
                .listRowInsets(EdgeInsets(top: 0, leading: 24, bottom: 14, trailing: 24))
                .plainRow()
            ForEach(model.playlist?.songs ?? []) { song in
                SongRow(
                    song: song,
                    isPlaying: model.playingSongID == song.id,
                    togglePlaying: { model.togglePlaying(song) },
                    remove: { remove(song) }
                )
                    .listRowInsets(EdgeInsets(top: 9, leading: 24, bottom: 9, trailing: 24))
                    .plainRow()
                    .swipeActions {
                        Button("Remove", role: .destructive) { remove(song) }
                    }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.defaultMinListRowHeight, 0)
        .disabled(isCreating)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button(isCreating ? "Creating playlist" : "Create in Apple Music") {
                Task { await model.createPlaylist() }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(isCreating)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(.ground)
        }
    }

    private func remove(_ song: MatchedSong) {
        withAnimation { model.remove(song) }
    }

    private func shortfall(of playlist: BuiltPlaylist) -> String {
        let missing = TimeInterval(playlist.missingMinutes * 60).minutesText
        return playlist.wasInterrupted
            ? "The connection dropped, so this is \(missing) short of your run. Go back and search again to fill it."
            : "\(missing) short of your run. Go back to add music or move the cadence."
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button("Back", systemImage: "chevron.left", action: model.startOver)
                .buttonStyle(RoundButtonStyle())
            TextField("Playlist name", text: $model.playlistName, axis: .vertical)
                .strideStyle(.title)
                .submitLabel(.done)
                .padding(.top, 12)
                .accessibilityLabel("Playlist name")
                .onChange(of: model.playlistName) { _, name in
                    // A vertical text field inserts a line break on Return. Treat it as Done.
                    guard name.contains("\n") else { return }
                    model.playlistName = name.replacing("\n", with: "")
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                }
            if let playlist = model.playlist {
                Text(playlist.summary)
                    .strideStyle(.body)
                    .foregroundStyle(.inkSecondary)
                if !playlist.coversRun {
                    Text(shortfall(of: playlist))
                        .strideStyle(.body)
                }
            }
        }
    }
}

private struct SongRow: View {
    let song: MatchedSong
    let isPlaying: Bool
    let togglePlaying: () -> Void
    let remove: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            Button(action: togglePlaying) {
                AsyncImage(url: song.track.artworkURL) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    Color.surface
                }
                .frame(width: 48, height: 48)
                .clipShape(.rect(cornerRadius: 8))
                .overlay {
                    Image(systemName: isPlaying ? "stop.fill" : "play.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.ink)
                        .frame(width: 28, height: 28)
                        .background(.ground, in: .circle)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isPlaying ? "Stop \(song.track.title)" : "Play \(song.track.title)")

            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(song.track.title)
                        .strideStyle(.strong)
                        .lineLimit(1)
                    Text(song.track.artist)
                        .strideStyle(.caption)
                        .foregroundStyle(.inkSecondary)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text(verbatim: String(song.stepsPerMinute))
                    .strideStyle(.figure)
                    .fixedSize()
            }
            .frame(minHeight: 48)
            .contentShape(.rect)
            .accessibilityElement()
            .accessibilityAddTraits(.isStaticText)
            .accessibilityLabel("\(song.track.title) by \(song.track.artist)")
            .accessibilityValue("\(song.stepsPerMinute) steps per minute")
            .accessibilityAction(named: "Remove", remove)
        }
    }
}

extension BuiltPlaylist {
    var summary: String {
        "\(songs.count == 1 ? "1 song" : "\(songs.count) songs"), \(duration.minutesText)"
    }
}

private extension View {
    func plainRow() -> some View {
        listRowBackground(Color.clear).listRowSeparator(.hidden)
    }
}
