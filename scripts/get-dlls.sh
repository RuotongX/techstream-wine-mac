#!/bin/bash
# Puts MVCI32.dll and wow64cpu.dll into $TSW_HOME/dll: your own build if TSW_DLL_DIR is set, else this repo's release.
set -euo pipefail
cd "$(dirname "$0")/.." && . scripts/common.sh
RELEASE="https://github.com/RuotongX/techstream-wine-mac/releases/download/v0.1.0"
mkdir -p "$TSW_HOME/dll"
while read -r sum f; do
  T="$TSW_HOME/dll/$f"
  if [ -n "${TSW_DLL_DIR:-}" ]; then cp "$TSW_DLL_DIR/$f" "$T"; echo "    $f from $TSW_DLL_DIR"; continue; fi
  if [ ! -f "$T" ] || ! sha_ok "$T" "$sum"; then curl -fsSL --retry 5 -o "$T" "$RELEASE/$f"; fi
  sha_ok "$T" "$sum" || die "Checksum mismatch: $T"
  echo "    $f ok"
done < config/dll.sha256
