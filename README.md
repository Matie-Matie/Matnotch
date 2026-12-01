# Mattch

**Mat + notch.** A personal macOS notch hub — hover the camera housing and it opens
into quick notes and a drag-and-drop file shelf.

Status: **Music + Shelf preview** — automatic Now Playing detection and a temporary drag-and-drop shelf. Notes UI is hidden.
The shelf holds references for the current app session; restarting clears it. Original files and saved notes remain untouched.

## Requirements

- macOS 14+ (built and tested on macOS 27.2.1)
- Command Line Tools (`xcode-select --install`). Full Xcode is optional.

## Build & run

```bash
./build.sh            # release build → .build/Mattch.app
./build.sh release run # build and launch
./build.sh debug      # debug build
```

The app is `LSUIElement` (no Dock icon, no menu bar item). Ad-hoc signed on every build.

## Quit

There is no Dock icon by design:

```bash
pkill -f "Mattch.app/Contents/MacOS/Mattch"
```

## What phase 0 does

- Detects the notch at runtime from `NSScreen.safeAreaInsets` +
  `auxiliaryTopLeftArea` / `auxiliaryTopRightArea`.
- Creates a borderless, non-activating `NSPanel` at `.statusBar` level that joins all
  Spaces and sits over fullscreen apps.
- Draws the island silhouette over the cutout (green stroke = temporary placement
  guide, removed in phase 1).
- Hides itself when no notched screen is present (external display / clamshell).

Measured on this Mac: notch **185 × 33.5 pt** at x 762.5 on a 1710 × 1107 pt display.

## What phase 1 does

- **Hover detection without permissions.** Adaptive polling of `NSEvent.mouseLocation`
  (60 Hz near the notch or while open, 180 ms when far). No Accessibility / Input Monitoring grant.
- **Fixed canvas, animated island.** The panel is a transparent canvas (612 × 404 —
  slightly larger than the island so the width spring can overshoot without hitting
  the window edge); the silhouette inside is animated by SwiftUI on Core Animation's
  clock. The canvas is click-through unless the island is open *and* the pointer is
  inside it.
- **Native spring motion.** One retargetable SwiftUI spring drives both dimensions
  from the top-center notch anchor (380 ms perceptual duration, 0.08 bounce).
  Closing uses a tighter 260 ms spring with no bounce.
- **Content resolves behind the surface.** A 45 ms lead lets the shell move first;
  content fades, scales (0.955 → 1) and resolves from a subtle 5 pt blur over
  220 ms. On close, content leaves in 100 ms. Reduce Motion snaps to the end state.
- **Deliberate hover.** Only the visible collapsed notch opens the island. The
  expanded footprint cannot reopen it during collapse. Returning to the actual
  notch can interrupt the spring. Escape requires leaving and reentering the notch.
- **Exit tolerance.** A 140 ms grace period and 6 pt of slack prevent edge jitter;
  returning cancels the pending exit. Clicks outside the island pass through.
- Tabs (Notes / Shelf) are interactive placeholders for phases 2–3.

## What phase 2 does

- **Notes pane.** One scratchpad with debounced autosave (450 ms) over SQLite, plus a
  recent-notes list that reopens the last note on launch.
- **Persistence.** `~/Library/Application Support/Mattch/mattch.sqlite` — WAL mode,
  system `libsqlite3`, no external dependencies.
- **Real text editing.** `NSTextView` wrapped in `NSViewRepresentable` so colors, undo
  and focus behave inside a borderless panel (SwiftUI's `TextEditor` fights it).
- **Writing notes.** Hover over the notch, click the scratchpad and type or paste.
  Click **New** for a separate note; edits autosave after a 450 ms pause.
- **Keys.** `⌘↩` save · `esc` close · `⌘Z` undo.
- **Focus is opt-in.** Hovering never steals the keyboard; the panel only becomes key
  when you click into it. Leaving restores the app you came from.

### QA hooks

```bash
MATTCH_EXPANDED=1 MATTCH_SEED_NOTE="hello" ./.build/Mattch.app/Contents/MacOS/Mattch
```

Seeds a note through the real save path and opens the island pinned.

## Layout

```
Sources/Mattch/
  App/     MattchApp.swift, AppDelegate.swift
  Core/    IslandModel.swift, Note.swift, Store.swift, NotesViewModel.swift
  Notch/   NotchGeometry.swift, NotchPanel.swift, NotchWindowController.swift,
           HoverMonitor.swift
  UI/      NotchRootView.swift, NotchShape.swift, NotesPane.swift, NoteEditor.swift
Resources/Info.plist
build.sh
```

## Roadmap

| Phase | Scope |
|---|---|
| 0 | Scaffold, notch geometry, static panel ✅ |
| 1 | Hover expand/collapse, click-through, native motion ✅ |
| 2 | Notes pane + SQLite ✅ |
| 3 | File shelf (drag in/out) |
| 4 | Settings, launch at login, polish |

## Hover regression checks

```bash
DEVELOPER_DIR=/Applications/Xcode-27.app/Contents/Developer swift test
```

Tests cover reentry during collapse, Escape under the pointer, exit grace
cancellation, the opening boundary, and repeated rapid open/close cycles.
The local developer-directory override supplies XCTest without changing xcode-select.

## Custom size

Click the gear beside the Shelf item count to open Mattch Settings. Width (400–820 pt) and height (300–650 pt) sliders resize the expanded shelf live. Settings save automatically across restarts; Reset to Default restores 560 × 384 pt. Sizes are limited to the current display. The physical notch stays unchanged.

## Now Playing

Music and Shelf tabs share the expanded island. When a media app reports Now Playing,
Mattch shows its artwork and playback status beside the collapsed notch. Hover to see
the title, artist, artwork, progress and previous / play-pause / next controls. Browser
videos are detected too when the browser publishes system Now Playing metadata.
Files dropped on the Music view switch to Shelf. No audio recording or cloud service
is used. The waveform is a playback-status symbol, not an audio spectrum.

Build using `./build.sh`: the signed app bundles MediaRemote Adapter, compiled locally
with Apple clang from the pinned BSD-3-Clause source in `Vendor/mediaremote-adapter`.
See its `UPSTREAM.md` and `LICENSE`. Plain `swift run` does not assemble these resources.
The adapter listens for events; Mattch terminates it on quit and shell SIGTERM. A fatal
helper failure shows a Reconnect button rather than repeatedly restarting the process.
Future macOS changes to the private MediaRemote framework may affect detection.

Verification: `DEVELOPER_DIR=/Applications/Xcode-27.app/Contents/Developer swift test`
includes stream framing and playing/paused progress tests. Playback controls require a
live player; tests do not send media commands.
