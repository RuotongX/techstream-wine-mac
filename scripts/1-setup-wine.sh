#!/bin/bash
# Step 1: Wine, a separate prefix, Microsoft runtimes, and the two DLLs this repo builds.
set -euo pipefail
cd "$(dirname "$0")/.." && . scripts/common.sh
need_desktop
[ "$(uname -m)" = arm64 ] && ! arch -x86_64 /usr/bin/true 2>/dev/null && die "Rosetta is missing. Run: softwareupdate --install-rosetta"
command -v winetricks >/dev/null && command -v cabextract >/dev/null || die "Run first: brew install winetricks cabextract"
mkdir -p "$TSW_HOME/downloads" "$TSW_HOME/dll"

if [ ! -d "$TSW_HOME/Wine Devel.app" ]; then
  say "Wine $WINE_VERSION"
  T="$TSW_HOME/downloads/wine-$WINE_VERSION.tar.xz"
  [ -f "$T" ] && sha_ok "$T" "$WINE_SHA256" || curl -fL --retry 5 -o "$T" "$WINE_URL"
  sha_ok "$T" "$WINE_SHA256" || die "Checksum mismatch: $T"
  tar -xJf "$T" -C "$TSW_HOME"
  xattr -dr com.apple.quarantine "$TSW_HOME/Wine Devel.app" 2>/dev/null || true
fi

say "MVCI32.dll and wow64cpu.dll"
scripts/get-dlls.sh

say "Wine prefix"
WINEDLLOVERRIDES="mscoree,mshtml=" wineboot --init
wineserver -w
# vcredist unpacks to the drive with the most free space, so z: must be writable. It also keeps Wine out of your home folder.
ln -sfn "$TSW_HOME" "$WINEPREFIX/dosdevices/z:"
# After wineboot, which needs Wine's own copy.
[ -f "$SYS64/wow64cpu.dll.orig" ] || cp "$SYS64/wow64cpu.dll" "$SYS64/wow64cpu.dll.orig"
cp "$TSW_HOME/dll/wow64cpu.dll" "$SYS64/wow64cpu.dll"
export WINEDLLOVERRIDES="mscoree,mshtml=;wow64cpu=n"

say "Microsoft runtimes (several minutes)"
for v in vcrun2008 vcrun2010 jet40 vcrun6 mfc42; do
  grep -qx "$v" "$WINEPREFIX/winetricks.log" 2>/dev/null && continue
  # winetricks refuses jet40 (Access database engine) in a 64-bit prefix unless forced. It works for 32-bit programs.
  F=(); [ "$v" = jet40 ] && F=(--force)
  echo "    $v"; winetricks -q ${F[@]+"${F[@]}"} "$v" >"$TSW_HOME/downloads/winetricks-$v.log" 2>&1 || die "winetricks $v failed, see $TSW_HOME/downloads/winetricks-$v.log"
done
wineserver -w
say "Done. Next: scripts/2-install-techstream.sh /path/to/Techstream_Setup.exe"
