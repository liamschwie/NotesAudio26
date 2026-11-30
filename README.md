<p align="center">
  <img src="icon.png" width="128" alt="NotesAudio26 icon">
</p>

<h1 align="center">NotesAudio26</h1>

<p align="center">A jailbreak tweak that redesigns the audio recording player in the stock Notes app to match the iOS 26 style.</p>

<p align="center">
  <a href="https://github.com/liamschwie/NotesAudio26/releases"><img src="https://img.shields.io/github/v/release/liamschwie/NotesAudio26?include_prereleases&label=release&color=7c3aed" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/iOS-14.0%2B-7c3aed" alt="iOS 14.0+">
  <img src="https://img.shields.io/badge/jailbreak-rootful%20%7C%20rootless%20%7C%20roothide-7c3aed" alt="Rootful, rootless and RootHide">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPLv3-7c3aed" alt="GPLv3"></a>
</p>

## How It Works

When you record or open an audio recording inside a note, the Notes app renders it with an `LPCaptionBarView` containing a play button and a small text stack. On older iOS versions this player looks dated and cramped.

NotesAudio26 restyles that caption bar into a rounded card and rebuilds its controls to match the iOS 26 design:

- The caption bar becomes a rounded, dynamic-color card that adapts to light and dark mode.
- The play button is replaced with a compact **Play** pill that expands into skip-back / play-pause / skip-forward transport controls while playing.
- The title is cleaned up (file extension stripped, single line) and a metadata line shows the recording's creation date and duration (`Audio · 3m`).
- During playback the metadata line turns into a live `MM:SS / MM:SS` progress timer.

All of this is done by hooking the app's private `LP*` and `IC*` view classes — no assets are modified.

## Installation

### From a .deb (Releases)

1. Download the package for your jailbreak from [Releases](https://github.com/liamschwie/NotesAudio26/releases):

   | Jailbreak | Package ends in |
   | --- | --- |
   | Rootless (Dopamine, palera1n) | `_iphoneos-arm64.deb` |
   | RootHide (Dopamine RootHide, Relaxin) | `_iphoneos-arm64e.deb` |
   | Rootful (unc0ver, checkra1n, palera1n rootful) | `_iphoneos-arm.deb` |

2. Install it with Sileo, Zebra, or Filza.
3. Fully close and reopen Notes.

### Building from source

Requires [Theos](https://theos.dev/docs/installation). RootHide packages also need [RootHide Theos](https://github.com/roothide/theos).

```bash
git clone https://github.com/liamschwie/NotesAudio26.git
cd NotesAudio26
make package FINALPACKAGE=1    # rootless package in packages/
./scripts/build-release.sh     # rootful, rootless and RootHide packages in packages/
```

## Technical Details

The tweak hooks several private Notes (`MobileNotes`) view classes:

1. **`LPCaptionBarView`** — On layout, restyles the surrounding `LPFlippedView` into a rounded card, recolors and truncates the title/date labels, and injects a duration/progress label built from the recording's file attributes and `AVURLAsset` duration.

2. **`LPStreamingAudioPlayButtonControl`** — Draws the **Play** pill in the idle state and the three transport buttons (`gobackward.15`, `play.fill`/`pause.fill`, `goforward.15`) in the playing state. Playback is driven through `ICAudioController`'s `togglePlayPause`, `skipBackByInterval:`, and `skipAheadByInterval:`. A custom `hitTest:withEvent:` routes touches to the correct transport button.

3. **`LPPlayButtonView` / `LPTextView`** — Intercept `setFrame:` to pin the controls and text to stable positions, breaking the app's layout loop by feeding UIKit the values it already expects.

4. **`ICAudioBarView`** — Collapsed to zero height and hidden, removing the old audio bar.

Playback state transitions are observed via `audioPlayer:didTransitionToState:`, and the live timer is updated from `audioPlayer:didChangeProgress:`.

## Requirements

- Jailbroken iOS 14.0 or later (rootful, rootless, or RootHide)
- A tweak injection platform such as ElleKit, Substitute, or Substrate

## License

This project is made available under the [GNU GPLv3](LICENSE).

<sub>Made by [liamschwie](https://github.com/liamschwie) · [More tweaks](https://github.com/search?q=user%3Aliamschwie+topic%3Ajailbreak-tweak&type=repositories)</sub>
