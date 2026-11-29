# Itsova

> **Beta:** Itsova is in early development. Features and shortcuts may change, and bugs are expected.

**Itsova** is a lightweight screenshot and annotation utility for KDE Plasma on Wayland (`org.kde.KWin.ScreenShot2`). Lightweight here means: it reacts fast, needs few keys, and asks for nothing per capture. It combines repeatable, shortcut-bound fixed areas with an interactive capture overlay, screen recording, non-destructive vector annotations, floating screen pins, interval captures, optional local OCR, a Plasma panel widget, a scriptable CLI, and an optional local MCP server. Because taking a screenshot is sometimes not enough.

**Itsova** stands for **Itsova Takes Screenshots Or Videos, Actually**.

---

## Quick Start

1. Press `Print`. The full screenshot is already saved to `~/Pictures/itsova`, and the capture overlay opens on top.
2. Drag a rectangle, press `Ctrl+B`, give the area a name and, if you like, a shortcut. You can also set or change the shortcut later in *Settings → Targets*.
3. Press that shortcut from any application. Itsova captures the area straight to disk, without the overlay.

Installation: see [INSTALL.md](INSTALL.md).

## Why Itsova

- **Fixed areas with their own shortcut.** A saved area, monitor, window or group captures instantly, without opening the overlay. A group captures several targets from one frame per monitor, with one shared timestamp.
- **Per-monitor areas at native resolution,** also on setups with mixed scaling (see [Beta limitations](#beta-limitations)).
- **Repeat the last capture** with `Ctrl+Print`, or `itsova repeat` from a script.
- **Saved right away.** `Print` writes the screenshot to disk before you decide anything. The opt-in *Privacy Mode* keeps it in memory instead.
- **Recent captures at hand:** the tray's *Recent Captures* menu and the Plasma widget's grid of up to 16 tiles.
- **A small overlay with simple keys.** Buttons carry no labels, single keys pick the tools, and `F1` shows every key at once. In version 0.9.0, the overlay was measured visible 16 ms after Itsova received the shortcut with one monitor and 26 ms with two.

---

## Features

- **Fixed areas, groups, monitors, and windows:** Save named rectangular screen areas (single-monitor or spanning multiple monitors), group multiple targets, or capture an individual monitor, all monitors, or an open window via global KDE shortcuts (`KGlobalAccel`). Bind a shortcut in *Settings → Targets*, or set it when you save the area with `Ctrl+B`. Multi-monitor and fractional-scaling setups still need hands-on testing (see [Beta limitations](#beta-limitations)).
- **Interactive capture overlay (`Print`):** Capture in frozen or live mode, adjust selections with a pixel loupe and color picker, trigger saved areas directly, or annotate before saving/copying.
- **Screen recording:** Record a monitor, all monitors, a saved area, a drawn rectangle, or a single window to MP4 (H.264), GIF, or WebM (VP9) from the overlay (`Ctrl+R`), the widget, or `Ctrl+Shift+Print`, which repeats the last recording with the same target and settings and stops it on the second press (`Ctrl+Alt+Print` pauses), with pause, a recording indicator in the tray, and short hints for start, pause, stop and errors that stay out of the video. Recordings keep each monitor's native resolution. *Settings → Storage* sets the video quality (Low, Standard, High; the recording overlay can change it too, GIF has none) and an optional separate video folder; empty uses the screenshot folder. While recording, the video is written to a hidden `.itsova-rec-…` file in that folder and renamed to its final name only when it is complete. After a crash Itsova asks on the next start whether to keep or delete the unfinished file. A window recording contains only the window's content: KWin sends a new frame only when the window changes, so while the window is moved or stays still the video holds the last picture.
- **Non-destructive annotations & Quick Editor:** Draw on captures with *Markup* inside the capture overlay or open images standalone via `itsova -e <file>` (`itsova <files...>`). Available tools: `Select`, `Crop`, `Arrow`, `Rectangle`, `Ellipse`, `Pen`, `Marker`, `Text`, numbered `Step` counters, `Redact` (*Solid*, *Pixelate*, *Blur*), and `Spotlight` (*Rectangle*, *Ellipse*).
- **Pinned floating captures:** Keep screenshots floating always-on-top on your desktop. While a capture runs, pins paint themselves fully transparent, so they do not appear in screenshots; KWin's `excludeFromCapture` property did not achieve this in testing. A small KWin window script keeps pins above other windows and places them, and they can be restored across restarts.
- **Countdowns, intervals, history, and hooks:** Pre-capture countdown timers, timed interval captures (`--seconds`, `--max-captures`, `--max-minutes`, `--only-changed`), recent capture history (`itsova history`), desktop notifications, tray controls, and optional post-capture hooks.
- **Plasma widget (`plasmoid`):** *Groups*, *Areas* and *Screens* open menus that capture a target with one click; a small toolbar offers the delay, recording, the color picker and a new area; the grid shows up to 16 recent captures and grows with the popup, which you can resize. The widget opens by itself when the Print overlay closes (*Settings → General* turns this off). Follows your Plasma UI language.
- **Optional local OCR (`tesseract`):** Extract text from screenshots via *Copy Text* or `itsova capture --ocr`.
- **Export formats:** PNG, JPEG, WebP, AVIF, and JXL (WebP/AVIF/JXL require the corresponding Qt image-format plugins).
- **CLI & local stdio MCP server:** Scriptable JSON/stdout CLI (`capture`, `list`, `area`, `interval`, `overlay`, `history`, `mcp`) and an opt-in local JSON-RPC 2.0 stdio MCP server (`itsova mcp`).
- **19 UI languages:** English (base/fallback), Arabic, Chinese (Simplified & Traditional), Dutch, French, German, Hindi, Indonesian, Italian, Japanese, Korean, Polish, Portuguese, Russian, Spanish, Turkish, Ukrainian, and Vietnamese (*Settings → General → Language*).

---

## The Capture Overlay

`Print` saves the full screenshot of every monitor immediately and opens the overlay on top, frozen (the moment you pressed the key) or live (`Space` switches). The opt-in *Privacy Mode* in *Settings → General* keeps Print captures in memory instead: nothing is written to disk or copied to the clipboard until you save, copy, pin, or export, and captures you have not saved are lost if Itsova crashes. Direct fixed-area, monitor, and window shortcuts continue saving immediately to disk. `Ctrl+Print` repeats the last screenshot with the same target and format; before the first one it opens the overlay. One panel shows the actions of the current state: at the start *This Monitor*, *Monitors* (each monitor and *All Monitors*), *Windows*, *Areas*, *Record* (the same targets as a video), *Delay*, *Markup* and *More*; with a selection *Save*, *Copy*, *Pin*, *Copy Text*, *Record*, *Markup* and *More*. Buttons carry no labels: hovering shows the title, and after half a second a tooltip adds the shortcut. Windows, saved areas, the delay, the markup tools and less frequent actions open as drawers inside the panel. Drag the panel by its grip to move it, also to another monitor; it remembers its place per monitor. `F1` shows every title and key at once, together with the modifier keys. Without a selection the arrow keys move through the panel and its menus (Enter opens or runs, Escape steps back). Before anything is drawn, the window under the pointer (or the monitor, over the desktop or a full-screen window) is framed, and a click takes it.

| Key | Action |
|---|---|
| Drag | Draw a rectangle (`Shift` square, `Alt` from the center, `Space` repositions) |
| `1` / `2` | Capture this monitor / all monitors |
| `W` / `G` / `D` | Window list / saved areas / delay (in a list, `1`–`9` pick an entry) |
| `V A R E B M T N X S` | Markup tools: Select, Arrow, Rectangle, Ellipse, Pen, Marker, Text, Step, Redact, Spotlight |
| `Enter` / `Ctrl+C` / `P` / `O` | Save / copy / pin / copy text of the selection |
| `Ctrl+Shift+S` / `Ctrl+B` | Save as… / save as area |
| `I` | Pick a color (`Tab` cycles the format) |
| `Ctrl+E` | Open in the editor window |
| `Ctrl+R` | Record the selection as a video; without one, choose what to record |
| `F10` / `Ctrl+,` | More actions / settings |
| `Tab`, arrows | Move through the panel; `Enter` or `Space` presses the focused button |
| `F1` | Overview of all buttons, keys and modifiers |
| `Escape` | Step back, or close (with Privacy Mode off, the full screenshot stays saved) |

---

## Recording, Audio and the Print Key

- **Screen recording (`zkde_screencast_unstable_v1`):** KWin grants its screencast protocol through the desktop file (`X-KDE-Wayland-Interfaces=zkde_screencast_unstable_v1`); KPipeWire encodes the video. Because this is an unstable KDE Wayland protocol, upstream protocol changes and successor protocols are tracked in [#140](https://github.com/m00sfett/Itsova/issues/140). Itsova uses `ffprobe` and `ffmpeg` to hold the final picture until *Stop* and attach any audio.
- **Experimental recording audio:** Enable it under *Settings → Storage → Audio*, then pick audio sources in the overlay for MP4 or WebM recordings; the overlay keeps your last choice as the default for the next recording. System audio and window audio are alternative playback sources. A microphone can be added to either and is saved on a separate track. The audio feature is off on a fresh setup. Repeating a recording with `Ctrl+Shift+Print` uses its audio choice; GIF recordings stay silent. If a source is unavailable, video and any other available track continue. See [Audio compatibility](INSTALL.md#audio-compatibility) for build and runtime requirements.
- **Window application audio:** Choose the recorded window's application as the source. Itsova looks for a playback stream from the same process as the selected window. Audio can be shared by several windows of the same process. If the application uses a separate playback process, has no active stream, or has several matching streams, the video continues without application audio. Itsova will not substitute the system output.
- **Microphone choice:** With experimental audio enabled, *Settings → Storage* can use the system default or remember a specific microphone. The microphone is only used when selected in the recording overlay. If the saved device is disconnected, that recording continues silently until a working device is chosen.
- **Global `Print` key shortcut:** Itsova can register `Print` through KDE GlobalAccel to launch its capture overlay. To release the `Print` binding cleanly (for example before switching back to Spectacle or uninstalling), run:
  ```bash
  itsova --release-print-key
  ```

---

## Installation

Itsova needs a KDE Plasma Wayland session with KWin. [INSTALL.md](INSTALL.md) has the requirements and the full steps:

- **Arch Linux / CachyOS:** `PKGBUILD` recipes in [`packaging/arch/`](packaging/arch/), see [Arch Linux](INSTALL.md#arch-linux-pkgbuild).
- **Debian 13:** native recipe in [`packaging/debian/`](packaging/debian/), see [Debian and Ubuntu](INSTALL.md#debian-and-ubuntu). Ubuntu 24.04's Qt is too old.
- **openSUSE:** no RPM package yet, see [openSUSE](INSTALL.md#opensuse).
- **From source or under `~/.local`:** see [Build from source](INSTALL.md#build-from-source).

To uninstall, run `itsova --release-print-key` first.

---

## CLI Quick Reference

```bash
itsova overlay [--mode frozen|live] [--delay N]
itsova replay [--screen <name>] <file>
itsova record [--delay N] [--quality low|standard|high] <target>
itsova record --stop | --pause | --resume | --repeat
itsova record --status [--json]
itsova repeat
itsova capture <target|all|monitor:...|window:...> [--format png|jpeg|webp|avif|jxl] [--ocr] [--clipboard] [--stdout] [--no-save] [--json]
itsova list [--kind targets|monitors|windows] [--json]
itsova area add|edit|rename|remove ...
itsova interval start|stop|status ...
itsova history [--limit N] [--json]
itsova latency [--last N] [--json]
itsova logs [journalctl options]
itsova -e <file>
itsova mcp
itsova --verbose
itsova --release-print-key
```

Run `itsova <subcommand> --help` for full options.

### Logs

Itsova writes every capture, overlay session, recording start and stop (with who asked: tray, shortcut, D-Bus, quit, KWin) and every error to the user journal. `itsova logs` shows the last hour; pass `journalctl` options such as `-f`, `-n 200` or `--since today`. Detailed (debug) lines are off by default; turn them on in *Settings → General → Logging* or start the daemon with `itsova --verbose`. Logs never contain secrets, hook commands or file contents, only paths.

---

## Privacy & Security

Itsova runs locally on your machine:

- **No network requests from Itsova's code:** no telemetry, no crash uploads, no update checks. The binary still loads Qt Network and libcurl through the Qt Multimedia and KPipeWire libraries it links against. Itsova's source code contains no network calls.
- **Local storage & processing:** Screenshots, annotations, capture history, and configuration (`itsovarc`) are stored locally. OCR runs locally using the installed `tesseract` binary.
- **Redaction behavior:** *Solid* redaction overwrites the covered pixels with an opaque flat color so the original pixels are not present in the saved image — always use **Solid** for passwords, tokens, or sensitive text. *Pixelate* and *Blur* are visual obfuscation filters; neither has undergone an independent cryptographic or forensic reconstruction audit.
- **Security review status:** Itsova has not yet undergone an independent external security audit. A pre-`1.0.0` security review covering capture boundaries, redaction, file permissions, hooks, and the MCP server is tracked in [`docs/security-review-checklist.md`](docs/security-review-checklist.md) ([#143](https://github.com/m00sfett/Itsova/issues/143)).
- **Screen capture (`org.kde.KWin.ScreenShot2`):** Itsova installs a desktop file that declares `X-KDE-DBUS-Restricted-Interfaces=org.kde.KWin.ScreenShot2` and points `Exec=` at the installed binary. This is the access model KWin documents: KWin should only accept `ScreenShot2` requests from programs started through such a file. On the development system, KWin did not enforce it. Test programs without a matching file, including a plain Python script, received captures without a prompt, and the cause is not yet known. Do not treat this declaration as a security boundary against other programs in your session. Install Itsova with a matching prefix (or use `scripts/install.sh` for `~/.local`) and run the installed binary rather than running straight from a temporary build directory. When Autostart is enabled in settings, Itsova keeps the autostart `.desktop` entry pointing at the active binary.
- **Local MCP server (disabled by default):** `itsova mcp` exposes 10 local stdio tools (`list_targets`, `list_monitors`, `list_windows`, `capture_target`, `capture_region`, `capture_window`, `get_last_capture`, `start_interval`, `stop_interval`, `annotate_image`) and denies all calls until explicitly enabled under **Settings → Automation → Local MCP Server**. The access modes below limit MCP clients only; local D-Bus calls are outside them (see the D-Bus boundary below). Access scopes:
  - `Allowlist` — only pre-approved saved targets (`list_windows`, `capture_region`, and `capture_window` are blocked). `annotate_image` is allowed without a dialog, but only on an existing file inside Itsova's capture directory.
  - `ConfirmPerCapture` — asks the user via dialog before captures, interval starts, and annotations (showing the input file name, resolved output path, and overwrite warnings).
  - `FullSession` — allows all MCP tools without per-call confirmation for the configured session scope.
  - Across all MCP modes, `annotate_image` writes are confined to Itsova's configured capture directory, refuse symlinks, and refuse overwriting any existing file unless `overwrite=true` is passed explicitly.
  - **Session D-Bus boundary:** MCP access modes govern the MCP interface (`itsova mcp`) only. Local session D-Bus methods on `io.github.m00sfett.itsova.Control` (such as `CaptureSync`, used by the CLI and Plasma widget) are intentionally separate and follow the user's local D-Bus session boundary.
- **Optional OCR (`tesseract`):** Only executed locally when *Copy Text* or `itsova capture --ocr` is invoked. Requirements are in [INSTALL.md](INSTALL.md#requirements).

---

## Beta limitations

- Screen capture and recording require KDE Plasma on Wayland and KWin; other desktops are not supported.
- Some desktop configurations, including multiple monitors and fractional scaling, need further hands-on testing.
- Recording pause is unavailable with KPipeWire 6.3, including Debian 13.
- Translations are machine-generated and may contain errors.

---

## Translations

English is the source language. The 18 other UI languages were generated via machine/AI translation and may contain awkward phrasing or terminology issues. The Arabic layout (right-to-left) has been tested. Corrections and native-speaker pull requests are very welcome; the catalog helpers are described in [CONTRIBUTING.md](CONTRIBUTING.md#translations).

## Contributing

Tests include offscreen and nested-KWin tests, see [CONTRIBUTING.md](CONTRIBUTING.md).

---

## License

`itsova` is licensed under the **GNU Affero General Public License v3.0 or later** (`AGPL-3.0-or-later`) — see [`LICENSE`](LICENSE). Clean-room implementation: no source code is copied from Spectacle or other screenshot tools.
