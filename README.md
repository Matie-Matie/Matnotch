# Mattch

**Mat + notch.** A personal macOS notch hub — hover the camera housing and it opens
into quick notes and a drag-and-drop file shelf.

Status: **Phase 0** — notch geometry + panel placement.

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

## Layout

```
Sources/Mattch/
  App/     MattchApp.swift, AppDelegate.swift
  Notch/   NotchGeometry.swift, NotchPanel.swift, NotchWindowController.swift
  UI/      NotchRootView.swift, NotchShape.swift
Resources/Info.plist
build.sh
```

## Roadmap

| Phase | Scope |
|---|---|
| 0 | Scaffold, notch geometry, static panel ✅ |
| 1 | Hover expand/collapse, click-through, spring animation |
| 2 | Notes pane + SQLite + global hotkey |
| 3 | File shelf (drag in/out) |
| 4 | Settings, launch at login, polish |
