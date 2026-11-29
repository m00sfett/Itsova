# Contributing to Itsova

Build instructions and dependencies are in [INSTALL.md](INSTALL.md).

## Tests

- **Offscreen tests** (`ctest -LE nested`): QTest on Qt's `offscreen` platform; CTest sets it for every test, so no window ever appears on the desktop. These run on every build and in `install.sh`.
- **Nested-KWin tests** (`ctest -L nested`): each test starts a virtual `kwin_wayland` on a private D-Bus session with a throw-away home, runs the freshly built `itsova` there and drives it through D-Bus and KWin's fake input (`itsova-fakekey`); screenshots and files land in `<build>/nested/<test>/`. The desktop session is never touched. They need `kwin_wayland`, `wayland-scanner`, `python-dbus`, ImageMagick and FFmpeg, and are skipped otherwise. Run one by hand with `tests/nested/session.sh --help`.
- **Coverage**: `scripts/coverage.sh [build-dir]` builds with `--coverage`, runs the offscreen tests and writes a `gcovr` report (reported, no gate).
- **Mutation testing**: `scripts/mutate.sh [--docker] [--tests "<target>"] <src/file.cpp>...` runs [Mull](https://github.com/mull-project/mull) on the named files only and reports surviving mutants. Use `MULL_DIR` for a local Mull matching the installed clang's LLVM version, or `--docker` to run inside a Debian 13 (`trixie`) container with `clang-19` and Mull 19.
- Every code change starts with a failing test (red), then the fix (green).

## Translations

English is the source language (`i18n/itsova_en.ts` provides English plural rules). All user-visible strings go through `tr()` / KI18n.

Developer helpers for catalogs:

- Terminology and non-translatable technical terms: [`i18n/glossary.md`](i18n/glossary.md)
- Refresh `.ts`/`.po` catalogs from source: [`scripts/update-translations.sh`](scripts/update-translations.sh) (`<build-dir>`)
- Validate placeholders, accelerators, plural forms, and completeness: [`scripts/check-translations.py`](scripts/check-translations.py)

## Security

Security-relevant changes follow [`docs/security-review-checklist.md`](docs/security-review-checklist.md).
