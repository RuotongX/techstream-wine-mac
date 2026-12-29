# Notes for AI agents

Goal: Techstream (32-bit Windows, MFC, Access database) running in Wine on an Apple Silicon Mac, with a Mini-VCI cable (FT232R `0403:6001`, USB name `M-VCI`).
Read [README.md](README.md) first. The scripts are short: read them before you run them.

## Rules

- Ask the user for their own Techstream installer. This repo does not provide or link Toyota, Denso or XHorse files, and does not cover licensing.
- The user must agree before you write anything to a car: codes, Customize, active tests, sensor IDs. Read and save the old values first.
- Never use this setup for ECU reprogramming.

## Steps

1. `scripts/1-setup-wine.sh`. Check: `prefix/winetricks.log` lists `vcrun2008 vcrun2010 jet40 vcrun6 mfc42`.
2. `scripts/2-install-techstream.sh <installer>`. It is interactive. The user clicks through it.
3. `scripts/3-configure.sh`. Check: both ini files in `Techstream/Env` name `rMVCI - Mini-VCI`.
4. Open `Techstream.app`. Check with `open --env TSW_WINEDEBUG=+loaddll,err+all,fixme-all ...`: `techstream.log` shows
   `rMVCI\\MVCI32.dll` and `wow64cpu.dll`, both `native`, and no `page fault`.
5. With the cable in USB but not in the car: `j2534_*.log` shows `PTOpen` to `PTClose` with `STATUS_NOERROR`.

`TSW_NO_CABLE=1` skips the cable question. `TSW_HOME` moves the whole install, which is useful for a test next to a working one.

## Things that cost time

- **No desktop over ssh.** Wine needs the logged-in session. Put the command in a small `.app` bundle (`Contents/MacOS/run` plus an `Info.plist`
  with `CFBundleExecutable`), start it with `open -n`, and write its output to a file.
- **Do not replace `wow64cpu.dll` inside `Wine Devel.app`.** `wineboot` needs the original. Only the copy in the prefix's `system32` changes, with the override `wow64cpu=n`.
- **The patch belongs to one Wine version.** With another Wine, rebuild it from that version's `dlls/wow64cpu/cpu.c` (`WINE_TAG=wine-X.Y build/wow64cpu.sh`).
- **Random crashes are the Rosetta bug until shown otherwise.** Run `rosetta_test.exe` from the release: it must end with `done, wrong results 0`.
- **Kill the wineserver before starting Techstream in the sandbox.** Otherwise its processes join the old, unsandboxed one.
- **Window screenshots of Wine may come out black** when taken remotely. Read the controls with `EnumChildWindows` from a small Windows program instead.
- **Vehicle selection boxes fill only when dropped down.** Setting them by message without `CB_SHOWDROPDOWN` ends in a misleading `Fatal Error 0xC0040101`.
- **Techstream opens the cable by itself when it starts.** A second program talking to the cable at that moment gets `malformed reply`. Test the driver with Techstream closed.
- **Do not "correct" the 2 in `hold-port.pl` to 2000.** The unit is milliseconds, see *Speed* in the README.
- **Replace a loaded DLL with `mv`, not `cp`.**
- **A `j2534_*.log` reads like this:** `PTWriteMsgs` with `00 00 07 50 2a ...` is a request (CAN ID 750, address byte 2A), the next `PTReadMsgs` the answer.
  `7f xx 78` means "still working", not an error. Copy the logs before the next start.
