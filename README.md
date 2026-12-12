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
- Selecting a target for an edge arms the opposite edge of the target display to return, so every route works both ways.

## Features

- Multi-edge crossing. Enable any combination of left, right, top, and bottom edges per display.
- Multiple edges can point to the same target display.
- Automatic to-and-fro routes.
- Per-display configuration with four edges and dropdown targets.
- Adjustable sensitivity through `Defaults` keys.
- Menu bar app with no Dock icon.
- Auto-reconnect when displays change.
- Requires only Accessibility and Input Monitoring permissions.

## Requirements

- macOS 14 or later
- Swift 6.4

## Build and run

Simple run, with permissions attributed to your terminal:

```bash
swift run
```

Recommended packaged app, with permissions attributed to Edge Portals:

```bash
./scripts/make-app.sh
open EdgePortals.app
```

Grant permission once in System Settings, Privacy and Security, Accessibility and Input Monitoring. Add and enable Edge Portals. The app keeps checking and activates itself when you grant access.

Install to `/Applications`:

```bash
./scripts/install.sh
```

## Configure

Click the menu bar icon, then choose Settings. Each display lists four edges with a picker:

- Off: the cursor behaves natively at that edge.
- Right edge to External Display: pushing past the right edge jumps to the external display. The external display's left edge pushes back.

Settings persist across launches. On first launch the app configures the built-in display's right edge to the first external display.

## Advanced tuning

These values live in `UserDefaults` under `com.edgeportals.app`:

| Key | Default | Meaning |
| --- | --- | --- |
| `edgePortals.triggerThreshold` | 10.0 | Push-through points needed to fire a jump |
| `edgePortals.edgeTolerance` | 1.5 | Distance from the edge that counts as pinned |
| `edgePortals.landingInset` | 2.0 | Pixels inside the target display where the cursor lands |
| `edgePortals.momentumCarry` | 150.0 | How far past the edge the push carries into the target. 0 lands at the edge |
| `edgePortals.warpCooldown` | 0.12 | Minimum seconds between jumps |

Example:

```bash
defaults write com.edgeportals.app edgePortals.triggerThreshold -float 5.0
```

Raise the threshold if brushing along an edge causes accidental jumps. Lower it for snappier crossings.


## Code signing and permissions

macOS records Accessibility and Input Monitoring grants against the app's code signature. An ad-hoc signature changes on every rebuild and invalidates grants.

`make-app.sh` looks for a real signing identity and falls back to ad-hoc:

- Apple Development identity: preferred. Add your Apple ID in Xcode, Settings, Accounts. A free account is enough.
- Self-signed code-signing certificate: create one in Keychain Access with Certificate Assistant.
- Explicit override: `EDGEPORTALS_SIGN_IDENTITY="<name or SHA-1>" ./scripts/make-app.sh`

A certificate-based signature keeps permissions valid across rebuilds. The first change from ad-hoc to a certificate requires granting permissions once.

## Prior art

- d-switch moves the cursor between displays by hotkey or four-finger tap, not by edge crossing.
- MousePortal teleports the cursor on Command-Tab.
- SwitchResX changes display arrangement but adds no cursor edges.
- LittleBigMouse and PowerToys CursorWrap are Windows-only equivalents.

That gap is why this app exists.

## License

Released under the [MIT License](LICENSE).
