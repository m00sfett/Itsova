# Pre-1.0.0 Security Review Checklist

Tracking issue: [#143](https://github.com/m00sfett/Itsova/issues/143) (originated from [#139](https://github.com/m00sfett/Itsova/issues/139)).

Itsova has not yet undergone an independent external security audit. Before tagging `1.0.0`, complete and record verification for each area below.

## 1. Screen Capture & Wayland / D-Bus Boundaries

- [x] Verify desktop-file interface declarations (`X-KDE-DBUS-Restricted-Interfaces=org.kde.KWin.ScreenShot2`, `X-KDE-Wayland-Interfaces=zkde_screencast_unstable_v1`) and document observed KWin enforcement behavior accurately.
- [x] Review the local session D-Bus interface (`io.github.m00sfett.itsova.Control`, including `CaptureSync`) and verify documentation clearly states it is governed by session D-Bus access, separate from MCP access modes.
- [x] Verify temporary files and PipeWire/Wayland handles are cleaned up on cancellation, crash recovery, or interrupted recordings.

## 2. Redaction

- [x] Verify **Solid** redaction replaces every covered device pixel (including fractional-DPI edge rounding in `redactionPhysicalRect`) with an opaque flat color so no original pixel data remains in the exported image.
- [x] Verify UI tooltips, MCP descriptions, and documentation consistently recommend **Solid** for sensitive text and frame **Pixelate** and **Blur** as visual obfuscation filters without claiming independent forensic/cryptographic certification.
- [x] Verify unredacted `Print` captures are not leaked to disk or clipboard when redaction is used (immediate-save default and opt-in Privacy Mode, #166).

## 3. File Permissions & Path Handling

- [x] Audit file creation modes for captures, `itsovarc`, capture history (`history.json`), thumbnails, and saved pins.
- [x] Verify symlink rejection and atomic write paths (`QSaveFile` / overwrite checks) across capture export, Quick Editor, and MCP `annotate_image`.
- [x] Verify all path-confinement checks resolve canonical paths and prevent directory traversal outside configured output directories.

## 4. Hooks & External Processes

- [x] Audit post-capture hook execution (command/argument passing, environment variables, error logging without leaking secrets or hook commands).
- [x] Audit external process invocations (`tesseract`, `ffmpeg`, `ffprobe`, `journalctl`) for argument injection (`--` separators / explicit `QProcess` argument lists, no shell interpolation), stdin/stdout handling, and timeouts.

## 5. Local MCP Server (`itsova mcp`)

- [x] Verify MCP stays disabled by default until explicitly enabled in Settings.
- [x] Verify all three access scopes (`Allowlist`, `ConfirmPerCapture`, `FullSession`) enforce their documented boundaries across all 10 tools.
- [x] Verify `ConfirmPerCapture` dialogs display full target/output/overwrite context and default to deny on close or timeout.
- [x] Verify `annotate_image` enforces capture-directory confinement, symlink rejection, and explicit `overwrite=true` for any existing target file across all access modes.

## Review record

### 2026-11-28 — manual review at 0.13.4 (`main` at 093b60e)

A manual code review against this checklist; not an independent external audit.

1. **Boundaries.** The desktop file declares both interfaces; the README already states that KWin did not enforce `ScreenShot2` on the development system and that the session D-Bus interface is separate from MCP access modes. The new D-Bus methods (`StartRecordingWithQuality`, `RepeatLastScreenshot`, `RepeatLastRecording`, signal `ShowWidget`) follow the same session boundary. Recordings now use a hidden file in the target folder (#153): errors delete it, interruptions publish it, crashes leave it registered for a keep/delete prompt; audio uses anonymous `O_TMPFILE` files; the finalizer kills `ffmpeg` after its timeout and removes its temporary file.
2. **Redaction.** `redactionPhysicalRect` rounds outward (floor/ceil) and Solid fills opaque (alpha forced to 255), both covered by `redactiontest`. Tooltips, MCP descriptions and the README recommend Solid and call Pixelate and Blur visual obfuscation. Finding #175: since #166 the original stays by default after a redacting edit, and the dialog did not say it is unredacted; fixed with a warning in the dialog.
3. **Files and paths.** Captures 0644, history, thumbnails, pins, KWin scripts and the recording registry 0600, all through `QSaveFile`. `writeImageToFile` refuses symlinks; renames for the original dialog and recordings never replace an existing file; `annotate_image` resolves canonical paths and rejects symlinks. Finding #176: recordings were 0600 after #153; fixed.
4. **Processes.** Hooks use `QProcess::splitCommand` without a shell, a 5–300 s timeout and log only the outcome. `tesseract`, `ffmpeg`, `ffprobe` get explicit argument lists with absolute paths and timeouts; `journalctl` runs through `execvp`; the restart helper passes PID and path as positional arguments to `sh -c`.
5. **MCP.** Disabled by default (`[MCP] Enabled=false`); every capture tool and `get_last_capture`, `start_interval`, `stop_interval` run through `evaluateMcpAccess`; the confirmation dialog defaults to *Deny* and auto-denies after the countdown; `annotate_image` needs `overwrite=true` for an existing file in every mode (`mcptest`). Note: since #168 a Print screenshot is recorded with target `all`, so in Allowlist mode with `all` allowed, `get_last_capture` can return it.
