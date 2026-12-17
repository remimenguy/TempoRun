# Apple Music setup

TempoRun uses MusicKit, which signs its requests for the app's bundle ID. There is no key,
token or secret to store. It only needs MusicKit to be enabled for the App ID, once.

## Enable MusicKit

1. Sign in to [Certificates, Identifiers & Profiles](https://developer.apple.com/account/resources/identifiers/list)
   and choose the Squarepebble team.
2. Add an identifier, choose **App IDs**, then **App**.
3. Enter `TempoRun` as the description and `com.squarepebble.temporun` as an explicit bundle ID.
4. Open the **App Services** tab and select **MusicKit**.
5. Select **Continue**, then **Register**.

If the App ID already exists, open it and select MusicKit under App Services. Apple can take
a few minutes to apply the change.

## Prepare the iPhone

1. Subscribe to Apple Music with the Apple Account used on the iPhone.
2. In Settings, under Apps, then Music, turn on **Sync Library**.
3. Open TempoRun, tap **Find songs**, and allow access to Apple Music.

## Upload to TestFlight

1. Check that `Config/Local.xcconfig` holds your team ID (`DEVELOPMENT_TEAM = YOUR_TEAM_ID`).
   Git ignores this file, so the team ID never lands in the repository.
2. Increase `CURRENT_PROJECT_VERSION` in `project.yml`. Every upload needs a new number.
3. Generate the project with `xcodegen generate`.
4. In Xcode, choose **Product**, then **Archive**.
5. In the Organizer, choose **Distribute App**, then **App Store Connect**.

## Troubleshooting

| What you see | What to do |
| --- | --- |
| "Apple Music didn't accept TempoRun" or "Apple Music didn't respond" on every search | Check that MusicKit is enabled for the App ID, then wait a few minutes |
| "Apple Music needs your attention" | Open the Music app, sign in and accept any new terms |
| "TempoRun can't use Apple Music" | In Settings, open TempoRun and allow Media & Apple Music |
| "Sync Library is off" | Turn on Sync Library in the Music settings |
| "Songs couldn't be checked" | Check the internet connection |
