# Paster

Paster is a lightweight macOS menu bar app that pastes predefined text snippets with simple keyboard triggers.

The trigger model is intentionally simple:

- Tap `` ` `` (backtick)
- Then tap one digit key (`0` to `9`)
- Example: `` ` + 1 ``

## Features

- Menu bar app (no Dock icon)
- Create, edit, enable, disable, and delete snippets
- One snippet per shortcut digit (`0...9`)
- Trigger sequence support: `` ` `` then number
- Local-only storage (no cloud sync)
- Automatic insertion using paste with typing fallback
- In-app permission guidance

## Requirements

- macOS 13 or later
- Swift 5.10+
- Xcode Command Line Tools (or full Xcode)

## Installation

### Option 1: Run from source

```bash
cd /path/to/paster
swift build
swift run PasterApp
```

### Option 2: Build a `.app` bundle (recommended)

```bash
cd /path/to/paster
./scripts/package_app.sh
open ./dist/Paster.app
```

Built app bundle path:

`/Users/weihongda/projects/paster/dist/Paster.app`

## Permissions (Important)

Paster needs macOS permissions to capture key events and insert text in other apps.

Enable both for `Paster.app`:

1. `System Settings` -> `Privacy & Security` -> `Accessibility`
2. `System Settings` -> `Privacy & Security` -> `Input Monitoring`

After changing permissions, quit and reopen the app.

## How to Use

1. Launch `Paster.app`.
2. Click the Paster icon in the menu bar.
3. Click `New Snippet`.
4. Fill in:
   - `Title`
   - `Shortcut` digit (`0...9`)
   - `Content`
5. Click `Save`.
6. In any text field, trigger with `` ` `` then your digit.

Notes:

- If trigger characters appear in front of text (for example `` `1Hello``), update to the latest build and restart the app.
- The app clears trigger characters for shortcut-triggered insertion.

## Behavior and Scope

- Shortcut space is fixed to 10 combinations: `` ` + 0...9 ``.
- Snippets are stored locally in app preferences.
- Duplicate shortcuts are blocked.
- Disabled snippets are not active.

## Project Structure

- `Sources/PasterApp/`
  - `PasterApp.swift`: app entry and window management
  - `Views.swift`: menu bar UI, snippet editor/manager UI
  - `HotkeyManager.swift`: listens for `` ` `` then digit sequence
  - `PasteService.swift`: insertion and trigger cleanup
  - `AppModel.swift`: business logic and validation
  - `Models.swift`: snippet/shortcut data models
  - `Stores.swift`: local persistence
  - `PermissionService.swift`: privacy/permission helpers
- `scripts/package_app.sh`: builds and assembles `dist/Paster.app`
- `Resources/Info.plist`: app bundle metadata

## Troubleshooting

### Shortcut does not trigger

- Confirm Accessibility and Input Monitoring are enabled for `Paster.app`.
- Fully quit and relaunch app:

```bash
pkill -f PasterApp
open /Users/weihongda/projects/paster/dist/Paster.app
```

- Test in Notes or TextEdit first (before Terminal/IDE).

### App opens but no windows appear from menu actions

- Use latest packaged build in `dist/Paster.app`.
- Quit all old instances and relaunch from `dist/Paster.app`.

### `swift test` fails with XCTest warning

If your machine points to Command Line Tools only, XCTest may be unavailable. This does not block app build/run. To fix testing support, install/select full Xcode.

## Current Limitations

- No import/export yet
- No cloud sync yet
- No launch-at-login toggle yet
- Fixed trigger model only (`` ` + digit ``)
