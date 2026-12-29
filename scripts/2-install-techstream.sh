#!/bin/bash
# Step 2: runs your own Techstream installer in the prefix. Click through it as on Windows and keep the default folder.
set -euo pipefail
[ $# = 1 ] && [ -f "$1" ] || { echo "Usage: scripts/2-install-techstream.sh /path/to/Techstream_Setup.exe" >&2; exit 1; }
SETUP="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
cd "$(dirname "$0")/.." && . scripts/common.sh
need_desktop
[ -f "$WINEPREFIX/winetricks.log" ] || die "Run scripts/1-setup-wine.sh first."
export WINEDLLOVERRIDES="mscoree,mshtml=;wow64cpu=n"
# z: is $TSW_HOME, so the installer has to be inside it. cp -c makes an APFS clone that takes no extra space.
mkdir -p "$TSW_HOME/downloads"; cp -c "$SETUP" "$TSW_HOME/downloads/setup.exe" 2>/dev/null || cp "$SETUP" "$TSW_HOME/downloads/setup.exe"
say "Starting the installer"
wine 'Z:\downloads\setup.exe' || echo "    (installer exit code $?)"
wineserver -w
rm -f "$TSW_HOME/downloads/setup.exe"
[ -f "$TS_ROOT/bin/Techstream.exe" ] || die "Techstream.exe is not in $TS_ROOT/bin. Was the installer cancelled, or another folder chosen?"
say "Installed. Next: scripts/3-configure.sh"
