# NotesAudio26

A jailbreak tweak that redesigns the audio recording player in the stock Notes app to match the iOS 26 style.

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

1. Download the latest `.deb` from [Releases](../../releases)
2. Transfer to your device and install with Filza or your package manager
3. Respring

### Building from source

Requires [Theos](https://theos.dev/docs/installation).

```bash
git clone https://github.com/liamschwie/NotesAudio26.git
cd NotesAudio26
make package
```

The `.deb` will be in the `packages/` directory. The default build targets **rootless** jailbreaks (Dopamine, palera1n). For rootful jailbreaks, remove the `THEOS_PACKAGE_SCHEME = rootless` line from the Makefile.

## Technical Details

The tweak hooks several private Notes (`MobileNotes`) view classes:

1. **`LPCaptionBarView`** — On layout, restyles the surrounding `LPFlippedView` into a rounded card, recolors and truncates the title/date labels, and injects a duration/progress label built from the recording's file attributes and `AVURLAsset` duration.

2. **`LPStreamingAudioPlayButtonControl`** — Draws the **Play** pill in the idle state and the three transport buttons (`gobackward.15`, `play.fill`/`pause.fill`, `goforward.15`) in the playing state. Playback is driven through `ICAudioController`'s `togglePlayPause`, `skipBackByInterval:`, and `skipAheadByInterval:`. A custom `hitTest:withEvent:` routes touches to the correct transport button.

3. **`LPPlayButtonView` / `LPTextView`** — Intercept `setFrame:` to pin the controls and text to stable positions, breaking the app's layout loop by feeding UIKit the values it already expects.

4. **`ICAudioBarView`** — Collapsed to zero height and hidden, removing the old audio bar.

Playback state transitions are observed via `audioPlayer:didTransitionToState:`, and the live timer is updated from `audioPlayer:didChangeProgress:`.

## Requirements

- Jailbroken iOS device (rootless by default)
- Theos (only required to build from source)

## License

This project is made available under the [GNU GPLv3](LICENSE).
