#!/bin/bash
# Step 3: registers the open source driver, points Techstream at it, and builds Techstream.app.
set -euo pipefail
cd "$(dirname "$0")/.." && . scripts/common.sh
need_desktop
[ -f "$TS_ROOT/bin/Techstream.exe" ] || die "Run scripts/2-install-techstream.sh first."
export WINEDLLOVERRIDES="mscoree,mshtml=;wow64cpu=n"
wineserver -k 2>/dev/null || true; wineserver -w

say "Driver"
D="$WINEPREFIX/drive_c/Program Files (x86)/rMVCI"; mkdir -p "$D"
cp "$TSW_HOME/dll/MVCI32.dll" "$D/MVCI32.dll.new" && mv -f "$D/MVCI32.dll.new" "$D/MVCI32.dll"
cp config/rmvci.reg "$TSW_HOME/rmvci.reg"; wine regedit /S 'Z:\rmvci.reg'; rm -f "$TSW_HOME/rmvci.reg"

say "Techstream settings"
for f in IT3System.ini IT3UserCustom.ini; do
  F="$TS_ROOT/Env/$f"; [ -f "$F.orig" ] || cp "$F" "$F.orig"
  perl -0pi -e 's/(\[VIMDriver\]\r?\n)Name=[^\r\n]*(\r?\n)Device=[^\r\n]*/$1Name=rMVCI Mini-VCI$2Device=SOFTWARE\\PassThruSupport.04.04\\rMVCI - Mini-VCI/' "$F"
  grep -aq '^Device=SOFTWARE.PassThruSupport.04.04.rMVCI - Mini-VCI' "$F" || die "Could not set [VIMDriver] in $F"
done
# The installer adds two autostart entries. They only serve GTS DataSync, and one opens a .NET installer at every start.
find "$WINEPREFIX/drive_c" -path '*StartUp*' \( -name 'GTS-API Process.lnk' -o -name 'GTSdotNetChecker.lnk' \) -delete
wineserver -w

say "Techstream.app"
A="$TSW_HOME/Techstream.app"; rm -rf "$A"; mkdir -p "$A/Contents/MacOS"
cp config/Info.plist "$A/Contents/Info.plist"
cp config/techstream.sb scripts/common.sh scripts/hold-port.pl "$TSW_HOME/"
sed "s|@TSW_HOME@|$TSW_HOME|" scripts/launch.sh > "$A/Contents/MacOS/run"; chmod +x "$A/Contents/MacOS/run"
say "Done. Plug in the cable and open $A (you can move it to /Applications)."
