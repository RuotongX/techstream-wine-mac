#!/bin/bash
# Builds wow64cpu.dll from Wine's source plus patches/wow64cpu-rosetta.patch. Needs git and x86_64-w64-mingw32-gcc.
set -euo pipefail
cd "$(dirname "$0")/.."; ROOT=$PWD; WINE_TAG="${WINE_TAG:-wine-11.23}"; OUT="${1:-$ROOT/out}"; mkdir -p "$OUT" work
[ -d work/wine ] || git clone -q --depth 1 --branch "$WINE_TAG" --filter=blob:none --sparse https://github.com/wine-mirror/wine work/wine
cd work/wine; git sparse-checkout set include dlls/wow64cpu; git checkout -q -- dlls/wow64cpu/cpu.c; git apply "$ROOT/patches/wow64cpu-rosetta.patch"
CC=x86_64-w64-mingw32-gcc; B="$ROOT/work/obj"; mkdir -p "$B"
for l in ntdll wow64; do x86_64-w64-mingw32-dlltool -m i386:x86-64 -d "$ROOT/build/$l.def" -l "$B/lib${l}w.a"; done
$CC -O2 -nostdinc -isystem "$($CC -print-file-name=include)" -Iinclude/msvcrt -Iinclude -D__WINESRC__ -D__WINE_PE_BUILD -D_WIN64 -D_MSVCR_VER=0 \
  -DWINE_NO_TRACE_MSGS -fno-stack-protector -ffreestanding -fms-extensions -fno-builtin -w -c dlls/wow64cpu/cpu.c -o "$B/cpu.o"
$CC -shared -nostdlib -nodefaultlibs -Wl,--image-base,0x7a400000 -Wl,-e,DllMain -Wl,--dynamicbase -Wl,--no-insert-timestamp \
  -o "$OUT/wow64cpu.dll" "$B/cpu.o" "$ROOT/build/wow64cpu.def" -L"$B" -lntdllw -lwow64w
