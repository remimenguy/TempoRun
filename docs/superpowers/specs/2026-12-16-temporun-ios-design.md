# TempoRun for iPhone: design

## Intent

Remi runs with an iPhone and wants music that lands on every step. TempoRun takes a
running cadence, finds songs at that tempo, and creates a real playlist in Apple Music.
It replaces TempoMaker, a web app that only worked on a Mac in development mode and could
fill a playlist with unrelated songs.

## Goals

- Pick a cadence (140 to 190 steps per minute), the music, and the run length.
- Every song in the playlist has a measured tempo that fits the cadence.
- The playlist is created in the runner's Apple Music library with one tap.
- A clean, distinctive look: the approved "Stride" direction.
- Stable, tested code, with everything in English.

## Non-goals

- No web app, server, account or analytics.
- No pace tracking, workout recording or Apple Watch app.
- No App Store release yet (see Risks).

## Anti-goals

- Never add a song whose tempo is unknown or does not fit. A short playlist is better
  than a wrong one, and the app says when it is short.
- Never create a playlist without an explicit tap.

## Approaches considered

1. **All Apple (chosen).** MusicKit finds songs, Apple's MusicUnderstanding framework
   measures tempo on the device from each 30-second preview, MusicKit creates the playlist.
   No server and no secret key. Needs iOS 27.
2. **Deezer tempo data plus Apple Music.** Deezer returned a tempo for only 6 to 33 songs
   out of 50 in the genre charts we sampled, so most songs would be skipped.
3. **Web app with MusicKit JS.** Needs a private key and a server to sign tokens, and is a
   poor fit for a runner's phone.

In a Mac test, 32 of 37 songs matched the expected tempo, 6 of them at half time. The
expected values were recalled from memory, not taken from a reference database.

## Behaviour

- **Cadence match:** a song fits when its tempo, or twice its tempo, is within 4% of the
  cadence. An 83 BPM song fits a 166 cadence because the runner takes two steps per beat.
- **Effort names:** below 158 is an easy run, 158 to 171 steady, 172 and above fast.
- **Run length:** 15 to 180 minutes in steps of 5, default 35.
- **Music:** Pop, Rock, Hip-hop, Electronic, R&B, Latin, Afrobeats, My library.
  Selected sources are mixed evenly.
- **Selection:** no duplicate songs, at most two songs per artist, stop when the songs
  cover the run or after 400 songs checked.
- **Review:** the runner can play a song, remove it, and rename the playlist.
- **Playlist name:** effort plus cadence, for example "Steady run 165".
- **Settings** are remembered between launches. Measured tempos are cached.

## Look: Stride

Replaced on 2026-12-17 by [the Lap design](2026-12-17-temporun-lap-design.md).

| Token | Light | Dark | Use |
| --- | --- | --- | --- |
| Ground | `#EDF2F0` | `#0B2420` | Background |
| Surface | `#FFFFFF` | `#17403A` | Chips, round buttons |
| Ink | `#0C3A34` | `#EDF2F0` | Text, selected chips |
| Ink secondary | `#47665F` | `#A9C4BD` | Supporting text |
| Accent | `#FF7A3D` | `#FF7A3D` | Main button |
| Accent mark | `#E8590C` | `#FF7A3D` | Cadence marker, search progress |
| Apple Music | `#FA243C` | `#FA243C` | "Open in Music" button, with white text |
| On accent | `#0C3A34` | `#0C3A34` | Text on the accent |

Anybody for the cadence, titles and tempo figures; Instrument Sans for everything else.
The cadence figure narrows as the cadence rises: width 88 at 140, width 58 at 190.
Sentence case, no shadows, no gradients, touch targets of at least 44 points.

## Constraints

- iOS 27.0, iPhone, portrait, Swift 6 language mode, no third-party code.
- Bundle ID `com.squarepebble.temporun`, Squarepebble team (its ID lives in the ignored `Config/Local.xcconfig`).
- MusicKit must be enabled for the App ID on the Apple Developer portal.
- Creating playlists needs an Apple Music subscription with Sync Library on.

## Risks

- **Apple's licence.** The Developer Program agreement says MusicKit content may not be
  downloaded unless the documentation allows it. TempoRun keeps a preview only while it is
  measured. This must be clarified with Apple before any App Store release. Tempo analysis
  sits behind the `TempoAnalyzing` protocol so it can be replaced.
- **Simulator.** Apple Music access needs a signed-in device, so the simulator uses demo data.

## Left to the builder

File layout, search and progress screens, error wording, app icon, and the dark palette above.
