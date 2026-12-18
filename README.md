# TempoRun

TempoRun is an iPhone app for runners. Choose your cadence, your music and how long you'll
run. TempoRun finds songs that match your steps and creates the playlist in Apple Music.

## How it works

1. **Plan.** Set a cadence from 140 to 190 steps per minute, pick genres or your own
   library, and choose a length.
2. **Search.** TempoRun gets songs from Apple Music and measures each one's tempo on the
   iPhone. A song fits when its tempo, or twice its tempo, is within 4% of your cadence.
3. **Review.** Play songs, remove the ones you don't want, and rename the playlist.
4. **Create.** One tap saves the playlist in your Apple Music library.

When too few songs fit, TempoRun says how many minutes are missing. It never fills the gap
with songs that don't match.

**From the Home Screen.** Touch and hold the TempoRun icon and choose **New playlist** to
search with your last plan straight away. The TempoRun widget does the same with its own
cadence and length, set by editing the widget, so you can keep one per kind of run. It comes
in two sizes for the Home Screen and two for the Lock Screen.

There is no server, no account and no tracking.

## Requirements

- iPhone with iOS 27 or later
- An Apple Music subscription with Sync Library turned on
- Xcode 27 and [XcodeGen](https://github.com/yonaskolb/XcodeGen) to build it

## Build and run

Install XcodeGen once:

```bash
brew install xcodegen
```

Generate the Xcode project, then open it:

```bash
xcodegen generate && open TempoRun.xcodeproj
```

In the simulator the app uses demo songs, because Apple Music needs a signed-in device.
To run on an iPhone, put your Apple developer team ID in `Config/Local.xcconfig`, which Git ignores:

```bash
echo 'DEVELOPMENT_TEAM = YOUR_TEAM_ID' > Config/Local.xcconfig
```

Then enable MusicKit: see [Apple Music setup](docs/APPLE_MUSIC_SETUP.md).

| Launch argument | Effect |
| --- | --- |
| `-demo` | Uses demo songs on a device (debug builds only) |
| `-slow` | Slows the demo search down, to test cancelling |
| `-live` | Uses Apple Music in the simulator |

## Test

The logic, including tempo measurement, runs on the Mac:

```bash
swift test --package-path TempoRunKit
```

The UI tests walk through the app with demo songs and check accessibility:

```bash
xcodebuild test -project TempoRun.xcodeproj -scheme TempoRun -destination 'platform=iOS Simulator,name=iPhone 17'
```

## Documentation

- [Architecture](docs/ARCHITECTURE.md): how the code is organised and why
- [Apple Music setup](docs/APPLE_MUSIC_SETUP.md): MusicKit, signing and TestFlight
- [Design](docs/superpowers/specs/2026-12-16-temporun-ios-design.md): goals and rules
- [Look](docs/superpowers/specs/2026-12-17-temporun-lap-design.md): the Lap design, colours, type and icon

## License

The code is under the [MIT License](LICENSE). The fonts Sora and DM Mono are under the SIL
Open Font License; their licenses are in `App/Resources/Fonts`.
