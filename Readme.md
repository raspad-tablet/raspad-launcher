# RasPad Launcher — Wayland port

A full screen application menu with big targets, made for the touch screen of the
[RasPad](https://raspad.com) and usable on any touch screen.

![raspad-launcher](./docs/images/raspad-launcher.jpg)

This is a fork of [raspad-tablet/raspad-launcher](https://github.com/raspad-tablet/raspad-launcher),
which stopped in 2022 and was written for X11 and lxpanel. Raspberry Pi OS has since moved to
Wayland (labwc) and to another panel (wf-panel-pi); this branch makes the launcher work there.

> **License.** The original project carries no license, and neither does this fork: the
> changes are published to be useful, but nobody has been given the right to redistribute the
> original code. If you are SunFounder, please add one upstream.

## What changed

| | Original | This fork |
|---|---|---|
| Toolkit, build | Qt 5, qmake, prebuilt Buster/Bullseye binaries | Qt 6, CMake, built from source |
| Display server | X11 forced (`QT_XCB_GL_INTEGRATION`, software rendering) | native Wayland, X11 as fallback |
| Window | positioned and sized by hand | a full screen surface, placed by the compositor |
| Icons | hand made search in three fixed themes | the current icon theme (`QIcon::fromTheme`), SVG included |
| Home page | fixed list (Scratch, Minecraft, Ezblock…) | `home =` in the configuration file |
| Pages | — | **Radio** (`HamRadio`), empty pages are hidden, entries sorted by name |
| Sizes | fixed pixels | one `scale` factor |
| Power button | `lxde-pi-shutdown-helper` | `shutdown_command`, or the first helper found |
| Terminal | `lxterminal` | `terminal`, or the first found of `x-terminal-emulator`, `foot`, `lxterminal`, `xterm` |
| Error messages | a separate window (it closed the launcher under it) | a dialog inside the launcher |
| Desktop files | `OnlyShowIn` matched as substring, `Hidden` ignored | list match, `Hidden` honoured, user files override system ones |
| Install | script that overwrites the lxpanel configuration, user `pi` | `install.sh` in `~/.local`, the panel is not touched |
| Languages | en, de, zh | + it |
| Tests | none | the parsers are pure JavaScript modules with tests (`ctest`) |

Removed: the prebuilt binaries, the lxpanel profile, the auto rotator installer, the FAQ shortcut.

## Install

On Raspberry Pi OS / Debian 13 (Trixie):

```sh
git clone -b wayland https://github.com/manzolo/raspad-launcher
cd raspad-launcher
./install.sh --deps      # packages, build, install in ~/.local
~/.local/bin/raspad-launcher
```

To get a button in the panel of Raspberry Pi OS (wf-panel-pi), add `raspad-launcher` to the
`launchers=` line of `~/.config/wf-panel-pi/wf-panel-pi.ini`. The button runs
`raspad-launcher-helper`: one tap opens the launcher, the next one closes it. The stock menu
stays where it is.

`./uninstall.sh` removes everything but the configuration.

## Configuration

`~/.config/raspad-launcher/launcher.conf`, created from
[`packaging/launcher.conf.example`](packaging/launcher.conf.example) on first install:

```ini
home = chromium.desktop, pcmanfm.desktop, gqrx.desktop
shutdown_command = ~/bin/my-shutdown.sh
scale = 1.3
```

The launcher closes when an application is started, when another window takes the focus, with
a tap on the logo and with Esc.

## Build and test by hand

```sh
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build
ctest --test-dir build --output-on-failure     # needs qml6-module-qttest
```

Without the Qt Linguist tools (`qt6-tools-dev`, `qt6-l10n-tools`) the build goes on in English only.

To look at it without touching your session, run it in a headless labwc:

```sh
WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 \
  labwc -s 'sh -c "build/raspad-launcher & sleep 2; grim shot.png; labwc --exit"'
```

## Layout

- `launcher/src/` — C++: process start, file queries, configuration, icon provider
- `launcher/qml/Main.qml`, `Run.qml` — the interface
- `launcher/qml/desktopentry.js`, `execvalueparser.js`, `xdgdirectories.js` — desktop file, `Exec` and XDG
  parsing, without dependencies on the interface
- `tests/` — tests of the three modules above
- `packaging/` — desktop file, helper, example configuration
