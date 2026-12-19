# App Store listing

Everything App Store Connect asks for TempoRun, as submitted for 1.0.0 (build 7) on 2026-12-19. The app's
interface is in English; the listing's primary language is French, with English (U.S.) added. Keep this
file in step with the app at each release.

Screenshots come from `tools/store-screenshots.py`, which lays out iPhone 17 simulator captures
(Debug build, demo mode: launch with `-slow` to catch the search screen) in `AppStore/` (not committed).

## URLs

| Field | Value |
|---|---|
| Privacy policy URL (required) | https://temporun.remimenguy.site/confidentialite |
| Support URL (required) | https://temporun.remimenguy.site/assistance |
| Marketing URL | https://temporun.remimenguy.site/ |

## Text, English (U.S.)

**Name** (30): TempoRun: Run to the Beat ("TempoRun" alone is taken in English)

**Subtitle** (30): Running playlists at your pace

**Promotional text** (170):

```text
Set your cadence and the length of your run: TempoRun fills it with Apple Music songs whose beat lands on your stride.
```

**Keywords** (100 bytes):

```text
running,run,cadence,bpm,tempo,playlist,jogging,steps,pace,stride,marathon,workout,beat,music
```

**Description** (4000):

```text
TempoRun builds Apple Music playlists where every song lands on your running cadence.

Set your stride, from 140 to 190 steps per minute, and the length of your run. TempoRun looks through Apple Music and your library, measures the tempo of each song right on your iPhone, and keeps the songs whose tempo, or twice their tempo, falls within 4% of your cadence. The playlist is then saved in your Apple Music library, ready for your run.

• A cadence ruler you set with one finger, from 140 to 190 steps per minute
• Runs from 15 minutes to 3 hours
• Pop, rock, hip-hop, electronic, R&B, Latin, Afrobeats, or the songs in your own library
• Tap a cover to listen, swipe a song away, name your playlist
• A Home Screen widget and a quick action to start a new playlist
• No account, no ads, no tracking

TempoRun needs an Apple Music subscription with Sync Library turned on.
```

## Text, French

**Name**: TempoRun

**Subtitle**: Playlists au rythme de tes pas

**Promotional text**:

```text
Choisis ta cadence et la durée de ta sortie : TempoRun la remplit de morceaux Apple Music dont le tempo tombe sur ta foulée.
```

**Keywords**:

```text
course,courir,cadence,bpm,tempo,playlist,jogging,foulée,rythme,pas,marathon,sport,running,musique
```

**Description**:

```text
TempoRun crée des playlists Apple Music dont chaque morceau tombe sur ta cadence de course.

Règle ta foulée, de 140 à 190 pas par minute, et la durée de ta sortie. TempoRun cherche dans Apple Music et dans ta bibliothèque, mesure le tempo de chaque morceau directement sur ton iPhone, et garde ceux dont le tempo, ou deux fois le tempo, tombe à 4 % près sur ta cadence. La playlist est ensuite enregistrée dans ta bibliothèque Apple Music, prête pour ta sortie.

• Une règle de cadence qui se règle d’un doigt, de 140 à 190 pas par minute
• Des sorties de 15 minutes à 3 heures
• Pop, rock, hip-hop, électro, R&B, latino, afrobeats, ou les morceaux de ta bibliothèque
• Touche une pochette pour écouter, glisse pour retirer un morceau, nomme ta playlist
• Un widget pour l’écran d’accueil et un raccourci pour lancer une nouvelle playlist
• Pas de compte, pas de publicité, aucun pistage

TempoRun nécessite un abonnement Apple Music avec la synchronisation de la bibliothèque activée.

L’app est en anglais.
```

## Screenshots

Three per language, at the two sizes App Store Connect takes for iPhones with a Dynamic Island:
6.9" (1320 × 2868) and 6.3" (1206 × 2622, the required one). PNG without alpha.

1. Plan: "Set your stride." / "Règle ta foulée."
2. Search: "Tempo measured on your iPhone." / "Tempo mesuré sur ton iPhone."
3. Playlist: "A playlist on your beat." / "Une playlist à ton rythme."

The demo has no album art, so the confirmation screen, mostly artwork, is left out.

## App information

| Field | Value |
|---|---|
| Primary category | Music (Health & Fitness needs the account holder to declare the app is not a regulated medical device) |
| Secondary category | Sports |
| Copyright | 2026 squarepebble |
| Price | Free |
| Content rights | Yes, the app shows third-party content (the Apple Music catalog, through MusicKit and the user's subscription) |
| Age rating | 13+: infrequent profanity, references to alcohol or drugs, and mature themes, since the app shows and plays Apple Music songs without filtering explicit ones; "None" or "No" everywhere else |
| Availability | 174 countries and regions, all but mainland China (no ICP filing); not on Mac or Apple Vision Pro, where it was never tested |
| Release | Automatically once approved |
| App privacy | "No, we do not collect data from this app" (Data Not Collected): everything is processed on the device, and Apple Music requests go to Apple |
| Export compliance | `ITSAppUsesNonExemptEncryption` is `NO` in Info.plist: HTTPS only |
| Sign-in for review | None: no account |

## Notes for App Review (4000 bytes)

```text
TempoRun builds playlists in the user's Apple Music library from songs whose tempo matches a running cadence.

Requirements: an Apple Music subscription on the review device, with Sync Library turned on. There is no login and no account.

How to test:
1. Allow access to Apple Music when asked.
2. On "Plan your run", keep 165 spm and 35 min or drag the cadence ruler, and pick one or more music styles.
3. Tap "Find songs". The app searches Apple Music and measures the tempo of each candidate song on the device; this takes about a minute.
4. On the playlist, tap a cover to listen, swipe a song to remove it, then tap "Create in Apple Music".
5. Tap "Open in Apple Music" to see the playlist in the Music app.
The Home Screen widget and the quick action (touch and hold the app icon) start a new playlist.

How tempo is measured: for each candidate song, the app fetches its 30-second preview (Song.previewAssets), measures the tempo of its middle 15 seconds on the device with the MusicUnderstanding framework, and deletes the file at once. The preview is never played, kept or shared; only the tempo, a number, is kept on the device. Full songs play through MusicKit's ApplicationMusicPlayer.
```

## Apple's rules that apply

- **Apple Music in the metadata**: always "Apple Music" in full, never translated, never possessive,
  never called an app, never in the app's name. Album art and song titles may appear in screenshots
  that show the app working, not in other marketing.
- **Previews** (open): the Developer Program License Agreement (§3.3.6(D)) and the App Review
  Guidelines (4.5.2(i), 5.2.3) forbid downloading MusicKit content unless Apple's documentation allows
  it, and no documentation found on 2026-12-19 does, for previews or for MusicUnderstanding. Get
  Apple's written answer (an App Review appointment) before submitting, and add it to the review notes;
  if the answer is no, replace `PreviewTempoAnalyzer` (see ARCHITECTURE.md).
