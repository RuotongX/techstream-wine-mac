`wow64cpu-rosetta.patch` changes Wine's `dlls/wow64cpu/cpu.c` and is LGPL-2.1-or-later, like Wine. The workaround is CodeWeavers' (CW HACK 20760);
this version always uses it instead of detecting Rosetta first. It applies to `wine-11.23`.
