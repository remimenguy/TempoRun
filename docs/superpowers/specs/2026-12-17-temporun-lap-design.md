# TempoRun: the Lap design

Date: 2026-12-17. Replaces the "Look: Stride" section of
[the first design](2026-12-16-temporun-ios-design.md). Nothing else in the app changes:
the same four screens, the same rules for finding songs, the same Apple Music flow.

## Why

Rémi wanted a cleaner, more beautiful app that feels like a sports app (Strava), takes its
calm from [Kairio](https://kairio.remimenguy.site), and shows clearly that it is made for
Apple Music, through Apple Music's pink.

## Approaches

Three directions were drawn as mockups on the "TempoRun redesign" canvas:

- **Lap:** closest to Kairio. Warm white page, large white cards, Sora titles ending in a
  pink full stop, figures in a monospaced face like a stopwatch. Pink on Apple Music actions.
- **Split:** Strava-like. A dark block for the cadence, wide italic figures, stats in a grid.
- **Beat:** Apple Music forward. A pink cadence card and an all-pink final screen.

Rémi picked **Lap**, and the metronome icon "adapted more for running".

## Look

| Token | Light | Dark | Use |
| --- | --- | --- | --- |
| Ground | `#F5F4F1` | `#111113` | Background |
| Card | `#FFFFFF` | `#1D1D20` | Cards, chips, round buttons on the ground |
| Ink | `#131316` | `#F5F4F1` | Text, ruler marks, selected chips |
| Ink secondary | `#66666D` | `#A3A3AA` | Supporting text, labels |
| Line | `#E4E2DE` | `#2E2E33` | Dividers inside cards |
| Apple Music pink | `#FA243C` | `#FA243C` | Main buttons, cadence marker, search progress, the full stop |

- **Type:** Sora SemiBold for the wordmark, titles and buttons. DM Mono Medium for every
  figure (cadence, minutes, tempos, stats). SF Pro for running text. All of it scales with
  the runner's text size.
- **Titles** end with a pink full stop: "Plan your run.", "Finding songs.", "In Apple Music."
- **Apple Music is visible everywhere:** a subtitle that says what the app does, and every
  main button in Apple Music's pink. "Open in Music" becomes "Open in Apple Music". (An
  "Apple Music" badge at the top right of the planning and search screens was removed on
  2026-12-18 at Rémi's request.)
- **Stats like a run summary:** the review screen shows songs, length and cadence side by
  side, label above figure. The final screen shows the playlist cover made from four song
  covers, with the same figures as small pills.
- **Shapes:** cards with 24-point corners, capsule buttons 58 points high, no shadows, no
  gradients, touch targets of at least 44 points.
- **Motion:** the cadence figure rolls from one number to the next as the ruler moves.

## Icon

Build 6 (2026-12-18, chosen by Rémi after several rounds): the bend of a pink athletics track
through the bottom-left corner, its centre on the diagonal so it meets the left and bottom edges at
the same distance from the corner, with four lanes between five lines in the page colour. Build
5's big eighth note sits in the middle on top, without its speed lines, with a thin border in the
page colour so it stays clear over the lane lines. Dark version: #111113 page, light note. The note
is never white on a solid pink field, so it can't be mistaken for the Music app's icon.
`tools/make-app-icon.swift` draws both files.

## Calls made without Rémi (easy to change)

- Dark mode stays, with the dark palette above.
- The search screen, which had no mockup, follows the same pattern: a card with the minutes
  found in large figures and the ruler filling with pink.
- Every main button is pink, including "Find songs", as in the mockups.
- Build 3 of version 1.0.0, since 1.0.0 is not on the App Store yet.
