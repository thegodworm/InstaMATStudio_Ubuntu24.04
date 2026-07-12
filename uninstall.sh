#!/bin/bash
#
# Uninstaller for the unofficial InstaMAT Studio Ubuntu/Debian install.
#
# Usage:
#   sudo ./uninstall.sh

set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
    echo "...re-running under sudo (you may be prompted for your password)"
    exec sudo --preserve-env=HOME "$0" "$@"
fi

if [ ! -d /opt/InstaMATStudio ] && [ ! -f /usr/bin/instamat-studio ]; then
    echo "InstaMAT Studio does not appear to be installed (nothing found at"
    echo "/opt/InstaMATStudio or /usr/bin/instamat-studio)."
    exit 0
fi

echo "...removing /opt/InstaMATStudio"
rm -rf /opt/InstaMATStudio

echo "...removing launcher, desktop entry, and icon"
rm -f /usr/bin/instamat-studio
rm -f /usr/share/applications/instamat-studio.desktop
rm -f /usr/share/icons/hicolor/256x256/apps/instamat-studio.png

command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database /usr/share/applications >/dev/null 2>&1 || true
command -v gtk-update-icon-cache >/dev/null 2>&1 && gtk-update-icon-cache -f /usr/share/icons/hicolor >/dev/null 2>&1 || true

cat <<EOF

======================================================================
Uninstall complete.

Note: user configuration and logs under ~/.config/InstaMAT and
~/.cache/InstaMAT are NOT removed automatically. Delete them manually
if you want a completely clean removal.
======================================================================
EOF
