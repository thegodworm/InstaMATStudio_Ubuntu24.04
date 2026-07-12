# InstaMAT Studio on Ubuntu (unofficial)

> **Fan-made / unofficial.** This is not an Abstract Group, InstaMaterial, or
> InstaLOD product, and is not affiliated with, endorsed by, or sponsored by
> any of them. "InstaMAT", "InstaMAT Studio", and "InstaLOD" are trademarks of
> their respective owners. This repo ships **no InstaMAT Studio binaries** —
> only an installer script and documentation. See [NOTICE.md](NOTICE.md).

InstaMAT Studio's official Linux installer only supports Rocky Linux, RHEL,
and AlmaLinux 8/9, via `dnf`. It doesn't officially support Ubuntu, Pop!_OS,
Debian, or any other distro. This repo makes the same vendor RPM installable
on Ubuntu/Debian-based systems, without needing `dnf`, `rpm`, or any RPM
database at all.

## Why this works

InstaMAT Studio's Linux build is fully self-contained: it bundles its own
Qt6, ICU, TBB, FBX SDK, Pixar USD, and TensorFlow under
`/opt/InstaMATStudio/lib`, and the main binary's RPATH points at that
directory relative to itself (`$ORIGIN/lib`). The vendor's `dnf`-based
installer mainly exists to pull in a handful of *system* libraries (X11, GL,
OpenSSL, curl, Kerberos, etc.) — and on Ubuntu 24.04 / Pop!_OS 24.04, every
one of those was already present and at a compatible or newer version. So the
RPM can simply be extracted and its files copied into place.

The one real incompatibility: the bundle only ships the Qt **xcb** platform
plugin, not the Wayland one. Under a Wayland session (the GNOME/Pop!_OS
default), the app tries to load a Wayland plugin that isn't there and crashes
on startup. This installer's launcher script forces `QT_QPA_PLATFORM=xcb`,
which runs fine under XWayland.

## Requirements

- A legitimate InstaMAT Studio license, and the official Linux installer RPM
  (`InstaMATStudio-<version>.rpm`) downloaded from your InstaMAT License
  Management account. **This repo does not include it** — `install.sh` will
  refuse to run without it.
- Ubuntu 24.04 / Pop!_OS 24.04 (what this was built and tested against).
  Other Ubuntu/Debian-family releases will likely work too, since the app
  bundles almost everything it needs, but haven't been tested — `install.sh`
  will warn (not block) if it doesn't recognize your distro.
- `rpm2cpio` and `cpio`. Both are tiny, standalone packages on Ubuntu/Debian
  (they do **not** pull in `rpm`/`dnf`); install with:
  ```bash
  sudo apt install rpm2cpio cpio
  ```

## Installation

1. Download your InstaMAT Studio Linux RPM from your InstaMAT account.
2. Place it in this directory, next to `install.sh`.
3. Run:
   ```bash
   sudo ./install.sh
   ```

This installs the application to `/opt/InstaMATStudio`, adds a
`instamat-studio` command, and adds a desktop menu entry under **Graphics**.

## Running

From your desktop's application menu, or from a terminal:

```bash
instamat-studio
```

## Uninstallation

```bash
sudo ./uninstall.sh
```

This removes `/opt/InstaMATStudio`, the launcher, the desktop entry, and the
icon. It does **not** remove `~/.config/InstaMAT` or `~/.cache/InstaMAT`
(user settings/logs) — delete those manually if you want a fully clean
removal.

## What's been verified

- Clean extraction and install on Pop!_OS 24.04 LTS.
- All shared library dependencies resolve with no `not found` entries.
- The application launches, opens its main window, and stays running without
  crashing (forcing the xcb Qt platform).

**Not verified**: full feature set, GPU/rendering behavior across different
drivers, or the license activation flow. If you hit issues beyond installation
itself, please open an issue with details.

## Troubleshooting

**`ERROR: No .rpm file found alongside this script.`**
You need to download the official installer RPM from your InstaMAT account
and place it next to `install.sh` — it isn't included in this repo.

**`ERROR: missing required tool(s): rpm2cpio cpio`**
`sudo apt install rpm2cpio cpio`

**Missing shared library warnings during install**
This was confirmed dependency-clean on Ubuntu 24.04 / Pop!_OS 24.04. On other
releases you may need a few extra packages — for example `libxcb-cursor0`,
which is the Ubuntu/Debian equivalent of the `xcb-util-cursor` dependency the
vendor's RHEL installer pulls in from EPEL.

**App doesn't appear in the application menu after install**
Log out and back in, or run `update-desktop-database`.

**Running the binary directly (not via `instamat-studio`) crashes on startup**
Set `QT_QPA_PLATFORM=xcb` before launching — the bundle doesn't ship a Wayland
Qt plugin. The installed launcher script does this for you.

## Forwarding to the vendor

This repo exists so Ubuntu users don't have to wait for official support, and
also as a working reference to hand to the InstaMAT/Abstract Group team,
in case it's useful input toward adding official Ubuntu/Debian support. If
they ship one, consider this repo obsolete.

## Files installed

| Path | Purpose |
|---|---|
| `/opt/InstaMATStudio/` | Application bundle |
| `/usr/bin/instamat-studio` | Launcher (forces `QT_QPA_PLATFORM=xcb`) |
| `/usr/share/applications/instamat-studio.desktop` | Desktop menu entry |
| `/usr/share/icons/hicolor/256x256/apps/instamat-studio.png` | Icon |

## License

The scripts and documentation in this repository are MIT-licensed — see
[LICENSE](LICENSE). InstaMAT Studio itself is proprietary software owned by
its vendor; see [NOTICE.md](NOTICE.md) for the full disclaimer.
