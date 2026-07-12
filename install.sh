#!/bin/bash
#
# Unofficial Ubuntu/Debian installer for InstaMAT Studio.
#
# InstaMAT Studio officially ships an installer for Rocky Linux / RHEL / AlmaLinux
# 8 and 9 only, via `dnf` and a signed RPM. This script does not use `dnf` or the
# RPM database at all: InstaMAT Studio's Linux build is fully self-contained (it
# bundles its own Qt6, ICU, TBB, FBX SDK, USD and TensorFlow under its own lib/
# directory with an $ORIGIN-relative rpath), so the RPM payload can simply be
# extracted and copied into place. Every dependency was confirmed to resolve
# cleanly against Ubuntu 24.04's system libraries.
#
# This script does NOT ship or download InstaMAT Studio itself. You must supply
# your own copy of the official installer RPM, obtained from your InstaMAT
# License Management account, in the same directory as this script.
#
# Usage:
#   sudo ./install.sh
#
# Expected to be run from a directory containing:
#   - InstaMATStudio-<version>.rpm  (obtain from your InstaMAT account, not included here)
#   - install.sh (this script)
#
# See NOTICE.md for the fan-port / trademark disclaimer.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$(realpath "${BASH_SOURCE[0]}")")" && pwd)"
RPM_FILE="$(ls -1 "${SCRIPT_DIR}"/*.rpm 2>/dev/null | head -1)"

if [ -z "${RPM_FILE}" ]; then
    echo "ERROR: No .rpm file found alongside this script." >&2
    echo "       Place your official InstaMATStudio-<version>.rpm (downloaded from" >&2
    echo "       your InstaMAT License Management account) in:" >&2
    echo "         ${SCRIPT_DIR}" >&2
    echo "       This repo does not include the RPM itself." >&2
    exit 2
fi

# Re-exec under sudo if not root.
if [ "$(id -u)" -ne 0 ]; then
    echo "...re-running under sudo (you may be prompted for your password)"
    exec sudo --preserve-env=HOME "$0" "$@"
fi

# Distro sanity check (informational only — this is an unofficial install path).
if [ -f /etc/os-release ]; then
    # shellcheck source=/dev/null
    source /etc/os-release
    case "${ID:-}:${ID_LIKE:-}" in
        ubuntu:*|pop:*|*:*ubuntu*|*:*debian*|debian:*)
            ;;
        *)
            echo "WARNING: ${PRETTY_NAME:-this distribution} was not used to validate this script." >&2
            echo "         It was built and tested on Pop!_OS 24.04 LTS (Ubuntu 24.04 base)." >&2
            read -rp "Proceed anyway? [y/N] " reply
            [[ "${reply,,}" == y* ]] || exit 0
            ;;
    esac
else
    echo "WARNING: /etc/os-release not found; cannot verify distribution. Proceeding anyway." >&2
fi

# Check for extraction tools.
MISSING_TOOLS=()
command -v rpm2cpio >/dev/null 2>&1 || MISSING_TOOLS+=("rpm2cpio")
command -v cpio >/dev/null 2>&1 || MISSING_TOOLS+=("cpio")
if [ "${#MISSING_TOOLS[@]}" -gt 0 ]; then
    echo "ERROR: missing required tool(s): ${MISSING_TOOLS[*]}" >&2
    echo "       Install with: apt install ${MISSING_TOOLS[*]}" >&2
    echo "       (these are small, standalone packages — they do not pull in rpm/dnf)" >&2
    exit 3
fi

echo "...extracting $(basename "${RPM_FILE}")"
WORKDIR="$(mktemp -d)"
trap 'rm -rf "${WORKDIR}"' EXIT
( cd "${WORKDIR}" && rpm2cpio "${RPM_FILE}" | cpio -idm --quiet )

if [ ! -d "${WORKDIR}/opt/InstaMATStudio" ]; then
    echo "ERROR: extraction did not produce opt/InstaMATStudio as expected." >&2
    echo "       This RPM's internal layout may differ from the version this script" >&2
    echo "       was built against (3.0). Please report this to the repo." >&2
    exit 4
fi

if [ -d /opt/InstaMATStudio ]; then
    echo "...an existing installation was found at /opt/InstaMATStudio and will be replaced"
fi

echo "...installing application bundle to /opt/InstaMATStudio"
rm -rf /opt/InstaMATStudio
cp -a "${WORKDIR}/opt/InstaMATStudio" /opt/InstaMATStudio
chown -R root:root /opt/InstaMATStudio
find /opt/InstaMATStudio -type d -exec chmod 755 {} +
find /opt/InstaMATStudio -type f -exec chmod 644 {} +
chmod 755 "/opt/InstaMATStudio/InstaMAT Studio"
find /opt/InstaMATStudio/lib -name '*.so*' -exec chmod 755 {} + 2>/dev/null || true
find /opt/InstaMATStudio/plugins -name '*.so' -exec chmod 755 {} + 2>/dev/null || true

echo "...installing desktop entry and icon"
if [ -f "${WORKDIR}/usr/share/applications/instamat-studio.desktop" ]; then
    install -Dm644 "${WORKDIR}/usr/share/applications/instamat-studio.desktop" \
        /usr/share/applications/instamat-studio.desktop
fi
if [ -f "${WORKDIR}/usr/share/icons/hicolor/256x256/apps/instamat-studio.png" ]; then
    install -Dm644 "${WORKDIR}/usr/share/icons/hicolor/256x256/apps/instamat-studio.png" \
        /usr/share/icons/hicolor/256x256/apps/instamat-studio.png
fi

echo "...installing launcher script"
LAUNCHER_TMP="$(mktemp)"
cat > "${LAUNCHER_TMP}" <<'LAUNCHER_EOF'
#!/bin/bash
# Bundle only ships the xcb Qt platform plugin (no wayland plugin);
# without forcing it, launch on a Wayland session crashes at startup.
export QT_QPA_PLATFORM=xcb
cd /opt/InstaMATStudio
exec ./'InstaMAT Studio' "$@"
LAUNCHER_EOF
install -Dm755 "${LAUNCHER_TMP}" /usr/bin/instamat-studio
rm -f "${LAUNCHER_TMP}"

echo "...checking runtime dependencies"
MISSING_LIBS="$(LD_LIBRARY_PATH="/opt/InstaMATStudio/lib" ldd "/opt/InstaMATStudio/InstaMAT Studio" 2>/dev/null | grep "not found" || true)"
if [ -n "${MISSING_LIBS}" ]; then
    echo "WARNING: some shared libraries could not be resolved:" >&2
    echo "${MISSING_LIBS}" >&2
    echo "         This was confirmed dependency-clean on Ubuntu 24.04 / Pop!_OS 24.04." >&2
    echo "         On other/older Debian-family releases you may need extra packages" >&2
    echo "         (e.g. libxcb-cursor0 — the Ubuntu equivalent of the xcb-util-cursor" >&2
    echo "         dependency the vendor's RHEL installer pulls from EPEL)." >&2
fi

command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database /usr/share/applications >/dev/null 2>&1 || true
command -v gtk-update-icon-cache >/dev/null 2>&1 && gtk-update-icon-cache -f /usr/share/icons/hicolor >/dev/null 2>&1 || true

cat <<EOF

======================================================================
Installation complete (unofficial Ubuntu/Debian build).

Launch from your desktop's application menu, or run:
  instamat-studio

To uninstall:
  sudo ./uninstall.sh

This is a fan-made installer, not an official InstaMAT/Abstract Group
product. See NOTICE.md for details.
======================================================================
EOF
