# MouseTrap

A free, open-source pointer finder for macOS.

MouseTrap draws a bright, high-contrast ring around your pointer when you move or click. When you need more help, lines cross the whole screen and meet at the pointer, so you can find it at a glance. It is useful on large screens, on several screens, on busy backgrounds, and for anyone who wants a pointer that is easier to see.

<!-- TODO: add a short GIF here, e.g. docs/demo.gif -->

## Features

- **Ring on movement.** A yellow ring with a black edge follows the pointer. It is visible on light and dark backgrounds. It fades when the mouse is still.
- **Click to show.** A click (or a Magic Mouse tap-to-click) shows the ring.
- **Pulse after a rest.** When you move the mouse after it has been still, a large ring shrinks onto the pointer.
- **Crosshair lines.** Full-screen lines meet at the pointer. Turn them on for a moment or keep them on.
- **Several screens.** The ring follows the pointer from screen to screen.
- **Menu bar only.** No Dock icon and no windows.
- **Private.** No network access, no data collection, and no special permissions.

## Keyboard shortcuts

| Shortcut | Action |
| --- | --- |
| Control + Option + F | Find the pointer now (pulse and lines) |
| Control + Option + C | Turn crosshair lines on or off |

## Settings

Click **◎** in the menu bar:

- Ring Around Pointer: on or off
- Crosshair Lines: on or off
- Show Only When Moving or Clicking: on, or keep the ring visible all the time
- Pulse When I Pick Up the Mouse: on or off
- Ring Size: Medium, Large, Huge, Giant
- Color: Yellow, Magenta, Cyan, Lime, White

MouseTrap saves your settings.

## Requirements

- macOS 12 Monterey or later
- Apple Silicon or Intel Mac

## Install

### Download

Get the latest `MouseTrap-<version>.dmg` from [Releases](https://github.com/nexobe/mousetrap/releases). Open it and drag MouseTrap to Applications. Release builds are signed with the NEXOBE INC Developer ID and notarized by Apple, so macOS opens them without a warning. To check a download, see [SECURITY.md](SECURITY.md).

### Build from source

You need the Xcode Command Line Tools (`xcode-select --install`).

```sh
git clone https://github.com/nexobe/mousetrap.git
cd mousetrap
./build.sh
open MouseTrap.app
```

Move `MouseTrap.app` to your Applications folder if you like.

### Start at login

Open **System Settings → General → Login Items**, click **+**, and choose `MouseTrap.app`.

## Tips

macOS has pointer settings that work well with MouseTrap. Open **System Settings → Accessibility → Display → Pointer**:

- Make the pointer larger.
- Change the pointer outline and fill colors.
- Turn on **Shake mouse pointer to locate**.

## How it works

MouseTrap is one Swift file (`main.swift`) with no dependencies. It puts a transparent, click-through window on each screen and draws the ring with Core Animation. It reads the pointer position 60 times a second. It uses Carbon hot keys for the shortcuts, so it does not need Accessibility permission.

## Contributing

Bug reports, ideas, and pull requests are welcome. Please open an issue first for large changes.

## License

[MIT](LICENSE)
