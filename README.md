# Edge Portals

<p align="center">
  <img src="docs/banner.svg" alt="Edge Portals" width="100%">
</p>

<p align="center">
  <a href="https://swift.org"><img alt="Swift 6.4" src="https://img.shields.io/badge/Swift-6.4-F05138?logo=swift&logoColor=white"></a>
  <a href="https://developer.apple.com/macos/"><img alt="macOS 14+" src="https://img.shields.io/badge/macOS-14%2B-000000?logo=apple&logoColor=white"></a>
  <a href="LICENSE"><img alt="License MIT" src="https://img.shields.io/badge/License-MIT-blue.svg"></a>
  <img alt="Menu bar app" src="https://img.shields.io/badge/Type-Menu%20Bar%20App-6C757D">
</p>

Edge Portals is a macOS menu bar app that lets the mouse cursor cross between displays on edges you choose. macOS only allows crossing where display rectangles touch. This app adds extra crossing edges, including several edges that lead to the same screen.

Example: an external display sits to the right of a MacBook. Natively the cursor can only cross along the overlapping strip. With Edge Portals, set both the top edge and the right edge of the MacBook to jump to the external display. Each crossing works both ways.

## How it works

- A listen-only `CGEventTap` observes mouse moves and drags.
- When the cursor pins at an enabled edge and keeps pushing past it, the app accumulates the push-through.
- After about 10 points of push-through, the app warps the cursor to the matching proportional position on the target display's opposite edge.
- Selecting a target for an edge arms the opposite edge of the target display to return. If that edge already leads elsewhere, the route is one way, and Settings says so.

## Features

- Multi-edge crossing. Enable any combination of left, right, top, and bottom edges per display.
- Multiple edges can point to the same target display.
- Optional corner dead zones, so portals don't clash with Hot Corners.
- Adjustable sensitivity (see Advanced tuning).
- Menu bar app with no Dock icon.
- Auto-reconnect when displays change.
- Requires only Accessibility and Input Monitoring permissions.

## Requirements

- macOS 14 or later
- Swift 6.4, only to build from source

## Install

1. Download `EdgePortals-<version>.dmg` from the [latest release](../../releases/latest).
2. Open the DMG and drag Edge Portals to Applications.
3. Open Edge Portals from Applications. macOS blocks the first launch because the app is not notarized.
4. Allow it once:
   - macOS 15 and later: open System Settings, Privacy & Security, scroll to Security, click **Open Anyway** next to the Edge Portals message, then confirm with **Open**.
   - macOS 14: Control-click the app, choose **Open**, then confirm with **Open**.
5. Grant **Input Monitoring** and **Accessibility** to Edge Portals in System Settings, Privacy & Security. The app detects the grants and starts working without a restart.

Releases are signed ad-hoc, so macOS asks for both permissions again after each update.

## Build from source

Run directly, with permissions attributed to your terminal:

```bash
swift run
```

Build the DMG:

```bash
./scripts/make-dmg.sh
```

Build and install to `/Applications`:

```bash
./scripts/install.sh
```

Other scripts:

| Script | Purpose |
| --- | --- |
| `scripts/reset-permissions.sh` | Reset the Input Monitoring and Accessibility grants |
| `scripts/uninstall.sh` | Remove the app, its settings and its permissions |

## Configure

Click the menu bar icon, then choose Settings. Each display lists four edges with a picker:

- Off: the cursor behaves natively at that edge.
- Right edge to External Display: pushing past the right edge jumps to the external display. The external display's left edge pushes back.

Settings persist across launches. The first time two displays are connected, the app configures the built-in display's right edge to the first external display and turns itself on.

Turn on **Corner dead zones** under General to keep portals off near the screen corners.

## Advanced tuning

Change these under **Advanced** in Settings. They are stored in `UserDefaults` under `com.edgeportals.app`:

| Key | Default | Meaning |
| --- | --- | --- |
| `edgePortals.triggerThreshold` | 10.0 | Push-through points needed to fire a jump |
| `edgePortals.edgeTolerance` | 1.5 | Distance from the edge that counts as pinned |
| `edgePortals.landingInset` | 2.0 | Pixels inside the target display where the cursor lands |
| `edgePortals.momentumCarry` | 150.0 | How far past the edge the push carries into the target. 0 lands at the edge |
| `edgePortals.warpCooldown` | 0.12 | Minimum seconds between jumps |
| `edgePortals.cornerDeadZoneSize` | 20.0 | Length of each corner dead zone, when dead zones are on |

Example:

```bash
defaults write com.edgeportals.app edgePortals.triggerThreshold -float 5.0
```

Raise the threshold if brushing along an edge causes accidental jumps. Lower it for snappier crossings.

## Code signing

macOS ties Accessibility and Input Monitoring grants to the app's code signature.

- `make-dmg.sh` signs ad-hoc by default, so no signing identity is embedded in a DMG you publish. An ad-hoc signature changes on every build, which invalidates earlier grants.
- `install.sh` uses the first Apple Development identity in your keychain when one exists, which keeps grants valid across rebuilds. The first switch from ad-hoc to a certificate requires granting permissions once.
- To choose an identity explicitly: `EDGEPORTALS_SIGN_IDENTITY="<name or SHA-1>" ./scripts/make-dmg.sh`

## Prior art

- d-switch moves the cursor between displays by hotkey or four-finger tap, not by edge crossing.
- MousePortal teleports the cursor on Command-Tab.
- SwitchResX changes display arrangement but adds no cursor edges.
- LittleBigMouse and PowerToys CursorWrap are Windows-only equivalents.

## License

Released under the [MIT License](LICENSE).
