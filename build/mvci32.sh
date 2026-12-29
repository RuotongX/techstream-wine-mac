#!/bin/bash
# Builds MVCI32.dll, the 32-bit J2534 driver, from the rMVCI fork. Needs git, rustup and i686-w64-mingw32-gcc.
set -euo pipefail
cd "$(dirname "$0")/.."; ROOT=$PWD; OUT="${1:-$ROOT/out}"; mkdir -p "$OUT" work
RMVCI_REPO=https://github.com/RuotongX/rmvci; RMVCI_COMMIT=9fed970cd2eb59eb5185406e1cc9f7d16f705af3; RUST=1.90.0
[ -d work/rmvci ] || git clone -q "$RMVCI_REPO" work/rmvci
cd work/rmvci; git fetch -q origin; git checkout -q "$RMVCI_COMMIT"
rustup toolchain install "$RUST" --profile minimal --target i686-pc-windows-gnu
# No link timestamp, so that the same source gives the same file.
export RUSTFLAGS="-C link-arg=-Wl,--no-insert-timestamp"
CARGO_TARGET_I686_PC_WINDOWS_GNU_LINKER=i686-w64-mingw32-gcc cargo "+$RUST" build --locked --release -p rmvci-j2534 --target i686-pc-windows-gnu
cp target/i686-pc-windows-gnu/release/rmvci_j2534.dll "$OUT/MVCI32.dll"
