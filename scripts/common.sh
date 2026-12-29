# shellcheck shell=bash disable=SC2034
# Shared settings. Sourced by the other scripts.
TSW_HOME="${TSW_HOME:-$HOME/techstream-wine}"
WINE_VERSION=11.23
WINE_URL="https://github.com/Gcenx/macOS_Wine_builds/releases/download/$WINE_VERSION/wine-devel-$WINE_VERSION-macos-x64.tar.xz"
WINE_SHA256=65b8b5c9a3efce2c9048e3f1210d2e16800266fd641b4ed608a74332fad23a40

export WINEPREFIX="$TSW_HOME/prefix"
export PATH="$TSW_HOME/Wine Devel.app/Contents/Resources/wine/bin:/opt/homebrew/bin:$PATH"
export WINEDEBUG="${WINEDEBUG:--all}" MVK_CONFIG_LOG_LEVEL=0
SYS64="$WINEPREFIX/drive_c/windows/system32"
TS_ROOT="$WINEPREFIX/drive_c/Program Files (x86)/Toyota Diagnostics/Techstream"

say() { printf '\n==> %s\n' "$*"; }
die() { printf '\nERROR: %s\n' "$*" >&2; exit 1; }
sha_ok() { [ "$(shasum -a 256 "$1" | cut -d' ' -f1)" = "$2" ]; }

# Wine needs the logged-in desktop. A plain ssh session has none, and installers then fail with odd errors.
need_desktop() {
  [ "$(launchctl managername 2>/dev/null)" = Aqua ] || die "Run this in Terminal on the Mac itself, not over ssh (see AGENTS.md for a way around it)."
}
