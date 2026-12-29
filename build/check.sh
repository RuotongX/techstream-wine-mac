#!/bin/bash
# Checks what matters about the two DLLs: machine type, exports, and no stray runtime dependency.
set -euo pipefail
cd "${1:-out}"; fail() { echo "FAIL: $*"; exit 1; }
imports() { x86_64-w64-mingw32-objdump -p "$1" | sed -n 's/.*DLL Name: //p' | tr 'A-Z' 'a-z' | sort -u; }
exports() { x86_64-w64-mingw32-objdump -p "$1" | sed -n '/Name Pointer. Table/,$p' | grep -oE '(PassThru|BTCpu|__wine_get)[A-Za-z_@0-9]+' | sort -u; }
file MVCI32.dll | grep -q 'PE32 .*80386\|PE32 .*Intel i386' || fail "MVCI32.dll is not 32-bit x86: $(file MVCI32.dll)"
file wow64cpu.dll | grep -q 'PE32+ .*x86-64' || fail "wow64cpu.dll is not x86-64: $(file wow64cpu.dll)"
[ "$(exports MVCI32.dll | grep -c '^PassThru[A-Za-z]*$')" = 14 ] || { exports MVCI32.dll; fail "MVCI32.dll should export 14 undecorated PassThru functions"; }
[ "$(exports wow64cpu.dll | wc -l)" = 9 ] || { exports wow64cpu.dll; fail "wow64cpu.dll should export 9 functions"; }
imports MVCI32.dll | grep -E 'libgcc|libstdc|winpthread' && fail "MVCI32.dll needs a MinGW runtime DLL"
[ "$(imports wow64cpu.dll | tr '\n' ' ')" = "ntdll.dll wow64.dll " ] || { imports wow64cpu.dll; fail "unexpected imports in wow64cpu.dll"; }
[ "$(x86_64-w64-mingw32-objdump -d wow64cpu.dll | grep -c 'rex.W lret\|lretq')" -ge 2 ] || fail "the Rosetta patch is not in wow64cpu.dll"
echo "both DLLs look right"; sha256sum MVCI32.dll wow64cpu.dll
