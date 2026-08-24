# ColorClip

A minimal, beautiful macOS **menu bar color picker**. Click the swatch in the
topbar, pick any color on screen with the native macOS magnifier loupe, and its
`#RRGGBB` HEX value is copied to your clipboard.

- Lives in the menu bar — no Dock icon.
- `⇧⌘C` picks from anywhere, without opening the menu (the shortcut is
  configurable in the popover).
- Copies in the format you choose: HEX, RGB, RGBA, HSL, HSB or SwiftUI `Color`.
- Remembers the last 8 colors; click a swatch to re-copy.
- Optional launch-at-login toggle.

Built with **Swift Package Manager** — compiles with a single command, **no
Xcode project** and no Xcode IDE.

---

## Requirements

- macOS 13 (Ventura) or newer.
- The Swift toolchain that ships with **Xcode Command Line Tools**:
  ```bash
  xcode-select --install
  ```
  (If you have Xcode installed, you already have it.)

## Build

From this folder:

```bash
./build.sh
```

This runs `swift build -c release` and assembles `dist/ColorClip.app`
(binary + `Info.plist` + app icon), then ad-hoc signs it.

## Run

```bash
open "dist/ColorClip.app"
```

Or drag `dist/ColorClip.app` into **/Applications** for a permanent install.

> First launch: because the build is unsigned (ad-hoc signed), Gatekeeper may
> block it. Right-click the app → **Open** → **Open** again to allow it once.
> After that it opens normally.

## How it works

| Piece | Technology |
| --- | --- |
| Menu bar popover | SwiftUI `MenuBarExtra` (`.window` style) |
| No Dock icon | `LSUIElement = true` + `.accessory` activation policy |
| Color picking | `NSColorSampler` — the native macOS eyedropper loupe (no screen-recording permission) |
| Clipboard | `NSPasteboard.general` |
| Global hotkey (default ⇧⌘C) | Carbon `RegisterEventHotKey` (no Accessibility permission needed) |
| Launch at login | `SMAppService.mainApp` (macOS 13+) |
| Persistence | `UserDefaults` (recent colors + login toggle) |

## Notes

- **Launch at login** uses `SMAppService`, which is most reliable once the app
  is in `/Applications`. If the toggle doesn't stick, move the app to
  `/Applications` and toggle again.
- Picking is triggered by the global shortcut only — the menu bar popover is a
  key window and would swallow the native loupe if picking started from a
  button inside it.
- No Screen Recording or Accessibility permission is required.

## Project layout

```
colorclip/
├── Package.swift
├── Info.plist
├── build.sh
├── Resources/
│   └── AppIcon.png
└── Sources/ColorClip/
    ├── ColorClipApp.swift        # App + AppDelegate + menu bar icon
    ├── ContentView.swift        # the popover panel
    ├── ColorStore.swift         # recent colors + settings + picker state
    ├── ColorFormat.swift        # HEX / RGB / RGBA / HSL / HSB / SwiftUI
    ├── HexUtils.swift           # NSColor <-> #RRGGBB
    ├── Hotkey.swift             # shortcut model + display string
    ├── HotkeyRecorderView.swift # shortcut recorder UI
    └── HotkeyManager.swift      # Carbon global hotkey
```
