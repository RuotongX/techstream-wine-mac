#!/bin/bash
# Puts MVCI32.dll and wow64cpu.dll into $TSW_HOME/dll: from TSW_DLL_DIR if set, else from this repo's release.
set -euo pipefail
cd "$(dirname "$0")/.." && . scripts/common.sh
mkdir -p "$TSW_HOME/dll"
for f in MVCI32.dll wow64cpu.dll; do
  if [ -n "${TSW_DLL_DIR:-}" ]; then cp "$TSW_DLL_DIR/$f" "$TSW_HOME/dll/$f"; echo "    $f from $TSW_DLL_DIR"; continue; fi
  die "no release yet"
done
