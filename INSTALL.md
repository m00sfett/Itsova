# Installing Itsova

Itsova requires a **KDE Plasma Wayland session with KWin**. Select “Plasma (Wayland)”
at login if your display manager offers more than one session. The first beta ships
an Arch Linux package recipe and source code; it does not yet ship `.deb` or `.rpm`
downloads. Install only packages built for your distribution and version.

- [Requirements](#requirements)
- [Audio compatibility](#audio-compatibility)
- [Arch Linux (`PKGBUILD`)](#arch-linux-pkgbuild)
- [Debian and Ubuntu](#debian-and-ubuntu)
- [openSUSE](#opensuse)
- [Build from source](#build-from-source)

---

## Requirements

Minimum required toolchain:

- **CMake** >= `3.25`, **Ninja**, C++ compiler
- **Qt 6** >= `6.8` (`qt6-base`, `qt6-tools` / `linguist` tools)
- **Qt 6 Multimedia** (`qt6-multimedia`, Debian `qt6-multimedia-dev`), required by the build
- **KDE Frameworks 6** >= `6.13` (`KConfig`, `KDBusAddons`, `KGlobalAccel`, `KI18n`, `KNotifications`, `KStatusNotifierItem`, `KWidgetsAddons`, `KXmlGui`)
- **Screen recording:** Qt Wayland (`qt6-wayland`, Debian `qt6-wayland-dev`), `plasma-wayland-protocols` (build), KPipeWire >= `6.3` (`kpipewire`, Debian `libkpipewire-dev`), FFmpeg (`ffmpeg`), and LayerShellQt for the recording hints (`layer-shell-qt`, Debian `liblayershellqtinterface-dev`)
- **Python 3** (build/test translation validation) & **gettext** (`msgfmt` for Plasma widget catalogs)
- **Runtime:** KDE Plasma Wayland (`kwin` with `ScreenShot2`), `hicolor-icon-theme`
- **Optional build:**
  - PulseAudio client library (`libpulse`, Debian `libpulse-dev`) for recording audio, see [Audio compatibility](#audio-compatibility)
- **Optional runtime:**
  - `qt6-imageformats` (Arch) / `qt6-image-formats-plugins` (Debian) for WebP and extra export formats
  - `tesseract` + traineddata packs (e.g. `tesseract-data-eng`) for OCR
  - `plasma-workspace` for the Plasma widget

## Audio compatibility

Audio uses the PipeWire PulseAudio service (`pipewire-pulse`) and FFmpeg (`ffmpeg` and `ffprobe`).
MP4 needs FFmpeg's `aac` encoder and WebM needs the `libopus` encoder. Window audio also needs an
identifiable playback stream and a direct route through PipeWire. KPipeWire still handles video
and keeps its existing minimum of 6.3.

| Target | Audio availability |
| --- | --- |
| Arch Linux / CachyOS with KDE Plasma Wayland | The current package recipes include the audio backend. Capture and fallback were exercised on CachyOS using an isolated PipeWire session. |
| Debian 13 with KDE Plasma Wayland | The package builds with audio enabled and the distribution's KPipeWire 6.3. Pause remains unavailable on that KPipeWire version. |
| Other Linux source builds | CMake includes the backend when `pkg-config` can find `libpulse`. A build without it or with `-DITSOVA_ENABLE_AUDIO=OFF` supports silent video recordings. |

Audio remains off by default on every target. A missing audio service or source leaves video recording available.

---

## Arch Linux (`PKGBUILD`)

Packaging files are provided in [`packaging/arch/`](packaging/arch/):

- **Development package (current `main`):** [`packaging/arch/itsova-git/PKGBUILD`](packaging/arch/itsova-git/PKGBUILD)
  ```bash
  cd packaging/arch/itsova-git
  makepkg -si
  ```
- **Beta release package:** Download the checksum-verified [`PKGBUILD` from the v0.12.0-beta.1 release](https://github.com/m00sfett/Itsova/releases/tag/v0.12.0-beta.1), then run `makepkg -si` in its directory. The template in this repository requires a checksum update for each release.

For example, after downloading the release's `PKGBUILD` into an empty directory:

```bash
cd /path/to/download-directory
makepkg -si
```

After installation, start **Itsova** from the application menu. To remove the
package, first run `itsova --release-print-key`, then `sudo pacman -R itsova`
(or `sudo pacman -R itsova-git` for the development package).

## Debian and Ubuntu

Debian 13 provides the required toolchain. Ubuntu 24.04's standard Qt 6.4 is too
old; Ubuntu 26.04 has newer Qt and KDE Frameworks packages but has not been
tested with Itsova. A native packaging recipe is provided in
[`packaging/debian/`](packaging/debian/); build it on the target distribution
and version rather than assuming a package built elsewhere is compatible.

On Debian 13, install the build tools and dependencies and build from a checkout:

```bash
sudo apt update
sudo apt install git build-essential debhelper cmake ninja-build python3 gettext ffmpeg pkgconf libpulse-dev \
  qt6-base-dev qt6-multimedia-dev qt6-tools-dev qt6-tools-dev-tools qt6-l10n-tools \
  qt6-wayland-dev qt6-wayland-dev-tools plasma-wayland-protocols \
  libkf6config-dev libkf6globalaccel-dev libkf6statusnotifieritem-dev \
  libkf6notifications-dev libkf6dbusaddons-dev libkf6widgetsaddons-dev \
  libkf6xmlgui-dev libkf6i18n-dev libkpipewire-dev liblayershellqtinterface-dev \
  qt6-image-formats-plugins
git clone https://github.com/m00sfett/Itsova.git
cd Itsova
cp -a packaging/debian ./debian
dpkg-buildpackage -us -uc -b
sudo apt install ../itsova_*.deb
```

Then launch Itsova from the application menu. To uninstall, run
`itsova --release-print-key` and `sudo apt remove itsova`. Settings and captures
are kept. Package building on Ubuntu and installation in a Plasma session still
need testing.

## openSUSE

No RPM package is available yet. A build from source needs the versions listed
under [Requirements](#requirements); availability differs between openSUSE releases. RPM packaging
and installation have not yet been tested.

## Build from source

Install the dependencies listed under [Requirements](#requirements), obtain the source from the
[beta release](https://github.com/m00sfett/Itsova/releases/tag/v0.12.0-beta.1)
or clone the repository, and run the following in its root directory:

```bash
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr
cmake --build build
ctest --test-dir build --output-on-failure -LE nested
sudo cmake --install build
```

Alternatively, for a user installation under `~/.local`, run the script below
instead of the system-wide commands above. It builds and tests the app, refreshes
desktop caches, and may restart the Plasma shell to reload the widget:

```bash
./scripts/install.sh
```

`./scripts/install.sh` also accepts `--prefix DIR` and `--uninstall` (stops `itsova`, releases the `Print` shortcut via `--release-print-key`, and removes installed files while keeping `~/.config/itsovarc` and captures).

To verify compilation and tests against the minimum Qt 6.8 / KF 6.13 toolchain in a `debian:trixie` container (requires Docker):

```bash
./scripts/check-debian13.sh
```

Install Itsova with a matching prefix (or use `scripts/install.sh` for `~/.local`) and run the installed binary rather than running straight from a temporary build directory; see *Privacy & Security* in the [README](README.md#privacy--security) for why.
