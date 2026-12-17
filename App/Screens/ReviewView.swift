import SwiftUI
import TempoRunKit

/// Lets the runner listen to the songs, remove some, and create the playlist.
struct ReviewView: View {
    @Bindable var model: RunModel

    private var isCreating: Bool { model.phase == .creating }

    var body: some View {
        List {
            header
                .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 10, trailing: 20))
                .plainRow()
            ForEach(model.playlist?.songs ?? []) { song in
                SongRow(
                    song: song,
                    isPlaying: model.playingSongID == song.id,
                    togglePlaying: { model.togglePlaying(song) },
                    remove: { remove(song) }
                )
                    .listRowInsets(EdgeInsets(top: 7, leading: 20, bottom: 7, trailing: 20))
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
            Button {
                Task { await model.createPlaylist() }
            } label: {
                Label(isCreating ? "Creating playlist" : "Create in Apple Music", systemImage: "music.note")
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(isCreating)
            .padding(.horizontal, 20)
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
        VStack(alignment: .leading, spacing: 0) {
            ViewThatFits(in: .horizontal) {
                HStack {
                    backButton
                    Spacer()
                    Text("Tap a cover to listen")
                        .typeStyle(.caption)
                        .foregroundStyle(.inkSecondary)
                }
                backButton
            }
            TextField("Playlist name", text: $model.playlistName, axis: .vertical)
                .typeStyle(.name)
                .submitLabel(.done)
                .padding(.top, 16)
                .accessibilityLabel("Playlist name")
                .onChange(of: model.playlistName) { _, name in
                    // A vertical text field inserts a line break on Return. Treat it as Done.
                    guard name.contains("\n") else { return }
                    model.playlistName = name.replacing("\n", with: "")
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                }
            if let playlist = model.playlist {
                RunStats(songs: playlist.songs.count, minutes: playlist.minutes, cadence: model.plan.cadence.stepsPerMinute)
                    .padding(.top, 14)
                if !playlist.coversRun {
                    Text(shortfall(of: playlist))
                        .typeStyle(.body)
                        .padding(.top, 12)
                }
            }
        }
    }

    private var backButton: some View {
        Button("Back", systemImage: "chevron.left", action: model.startOver)
            .buttonStyle(RoundButtonStyle())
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
                Artwork(url: song.track.artworkURL)
                    .frame(width: 52, height: 52)
                    .clipShape(.rect(cornerRadius: 10))
                    .overlay {
                        Image(systemName: isPlaying ? "stop.fill" : "play.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(isPlaying ? .white : .ink)
                            .frame(width: 26, height: 26)
                            .background(isPlaying ? AnyShapeStyle(.appleMusicPink) : AnyShapeStyle(.card), in: .circle)
                    }
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isPlaying ? "Stop \(song.track.title)" : "Play \(song.track.title)")

            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(song.track.title)
                        .typeStyle(.songTitle)
                        .lineLimit(1)
                    Text(song.track.artist)
                        .typeStyle(.caption)
                        .foregroundStyle(.inkSecondary)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text(verbatim: String(song.stepsPerMinute))
                    .typeStyle(.value)
                    .fixedSize()
            }
            .frame(minHeight: 52)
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
    /// The playlist's length in whole minutes.
    var minutes: Int { Int((duration / 60).rounded()) }
}

private extension View {
    func plainRow() -> some View {
        listRowBackground(Color.clear).listRowSeparator(.hidden)
    }
}
