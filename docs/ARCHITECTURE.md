# Architecture

TempoRun has three parts.

| Part | Holds | Tested with |
| --- | --- | --- |
| `TempoRunKit` (Swift package) | Cadence rules, playlist building, tempo measurement, screen state | `swift test` on the Mac |
| `App` (iOS target) | SwiftUI screens, the Lap design, the MusicKit service, the Home Screen quick action | UI tests in the simulator |
| `Widget` (WidgetKit extension) | The "New playlist" widget for the Home Screen and the Lock Screen | By hand in the simulator |

`Shared/NewPlaylistLink.swift` is compiled into both the app and the widget. The widget does
not link `TempoRunKit`, which carries the audio analysis, so it stays light.

The package never imports MusicKit. It defines two protocols and the app supplies the real
versions, so every rule can be tested without an Apple Music account.

| Protocol | Real version | Test and demo versions |
| --- | --- | --- |
| `MusicService` | `AppleMusicService` | `DemoMusicService`, `StubMusic` |
| `TempoAnalyzing` | `PreviewTempoAnalyzer` | `DemoTempoAnalyzer`, `StubAnalyzer` |

## A search, step by step

1. `RunModel.findSongs()` asks `MusicService` for access, then for candidate songs.
2. `AppleMusicService` sends up to five batches. `CandidatePool` fills them from Apple Music
   playlists, genre charts and the runner's library. Sources are mixed evenly.
3. `PlaylistBuilder` skips repeated songs, other versions of the same song, and artists who
   already have two songs. It measures the rest, four at a time.
4. `PreviewTempoAnalyzer` downloads the 30 second preview, measures its middle 15 seconds with
   Apple's MusicUnderstanding framework, and deletes it. `TempoCache` keeps only the number.
5. `TempoMatcher` decides whether the tempo fits the cadence.
6. The search stops when the songs cover the run, after 400 songs, or when candidates run out.

## Screen state

`RunModel` is the only source of truth. Its `phase` decides which screen shows:

```text
setup -> searching -> review -> creating -> created
  ^          |           |                     |
  +----------+-----------+---------------------+
```

A failed search returns to `setup`. A failed creation returns to `review` with the songs kept.
`RunProblem` holds the wording for every failure.

`startNewPlaylist(cadence:minutes:)` jumps from any phase to `searching`, except while a
playlist is being saved. The quick action and the widget both reach it: the widget opens
`temporun://new-playlist?cadence=172&minutes=20`, and the quick action, which UIKit hands to
the scene delegate, becomes the same request without values, so the last plan is kept. A
widget's values become the plan, so the quick action then repeats the last run.

## Decisions

- **Measure tempo on the device.** Apple Music doesn't share tempo, and the public source we
  tried knew only 6 to 33 of every 50 chart songs.
- **Measure 15 seconds, not 30.** In a test with 38 songs the tempo was the same, in about
  half the time.
- **Ask Apple Music again when a request fails.** It sometimes refuses a burst of requests and
  accepts the same one a moment later.
- **Stop after ten failures in a row.** The phone is probably offline. Songs already found
  are kept; with none, the app reports the connection instead of "no songs fit".
- **Give up on creating after 30 seconds.** The runner gets the songs back, with advice to
  check Music first in case the playlist was saved.
- **Leave `review` before creating.** A second tap on Create then does nothing, so there is
  never a duplicate playlist.
- **Play full songs through MusicKit.** Apple requires its content to be played by its own
  player.

## Open question

Apple's Developer Program agreement says MusicKit content may not be downloaded unless the
documentation allows it. TempoRun keeps each preview only while measuring it. Ask Apple
before releasing on the App Store. If the answer is no, replace `PreviewTempoAnalyzer`;
nothing else depends on how tempo is measured.
