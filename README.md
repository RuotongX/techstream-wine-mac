# Techstream on a Mac with Wine, no Windows needed

Toyota/Lexus **Techstream** v18 running on an **Apple Silicon Mac** in **Wine**, talking to a car through a cheap
**Mini-VCI / M-VCI J2534 cable** (FT232R, USB `0403:6001`, XHorse or clone). No Windows, no virtual machine, about 2 GB.

It needs three things that are easy to miss:

1. **Another driver.** The cable's own `MVCI32.dll` is packed with a copy protector and crashes or hangs in Wine.
   [rMVCI](https://github.com/FletcherD/rmvci), an open source driver by FletcherD, replaces it.
2. **A Rosetta fix.** Without it, 32-bit Windows programs crash at random on Apple Silicon ([WineHQ bug 60034](https://bugs.winehq.org/show_bug.cgi?id=60034)).
3. **Old Microsoft runtimes**, one of which winetricks refuses to install unless forced.

This repo has scripts for all three. It contains **no Toyota, Denso or XHorse files**, and nothing about licensing or activation:
you need your own copy of the Techstream installer and your own licence. Not affiliated with any of these companies.

Using an AI agent? Point it at [AGENTS.md](AGENTS.md).

## What has been tested

| | Result |
|---|---|
| Lexus IS300h (AVE30), Mini-VCI cable, M1 MacBook Air, macOS 26.3 | Connects, reads trouble codes and live data |
| Tire-pressure sensor ID registration on that car | Works. It fails with this cable's own driver design, see [below](#tire-pressure-sensor-id-registration) |
| These scripts, from nothing, with the Techstream 18.00.008 installer | Installs, loads the driver, reaches the main window and its registration dialog |
| The released `MVCI32.dll` with the real cable, without a car | Every driver call answers as expected |
| Active tests, Customize, other cars, Techstream versions, cables or Macs | Not tested |

The car sessions used an earlier hand-made install with the same Wine, driver code and Rosetta fix.
The scripted install stops at the registration dialog (S314-01) until you enter your own key, so it has not been to a car yet.
That is one car, one cable and one Mac: reports are welcome in the issues.

## Install

You need an Apple Silicon Mac with [Homebrew](https://brew.sh), Rosetta (`softwareupdate --install-rosetta`) and your Techstream installer.
Run this in Terminal on the Mac itself, not over ssh:

```bash
brew install winetricks cabextract
git clone https://github.com/RuotongX/techstream-wine-mac
cd techstream-wine-mac
scripts/1-setup-wine.sh                                  # about 5 minutes
scripts/2-install-techstream.sh ~/Downloads/Techstream_Setup.exe   # click through it, keep the default folder
scripts/3-configure.sh
```

If a ".NET Framework" window appears at the end of step 2, close it.

Everything goes into `~/techstream-wine` (set `TSW_HOME` to change that). To uninstall, delete that folder.

## Use

Plug in the cable and open `~/techstream-wine/Techstream.app`. The first start asks for region, language and dealer details
(name, code and phone are required), then for your registration key. Then connect the cable to the car, switch the ignition on and connect as usual.

The app blocks network access for Techstream and keeps it out of your personal folders.
Start it with `open --env TSW_NETWORK=1 ~/techstream-wine/Techstream.app` if you need its online functions, such as the registration page.

**Do not use this for ECU reprogramming.** The cable's firmware breaks long messages, and an interrupted flash can brick an ECU.
Start with reading codes and data before you write anything.

## Problems and their causes

| What you see | Cause and fix |
|---|---|
| `Unhandled page fault on read access to 00002EC5` (or `2DC1`, `4ECD`, `5ECD`) in `wow64cpu.dll`; Techstream closes by itself | The Rosetta bug. The patched `wow64cpu.dll` is missing or `WINEDLLOVERRIDES` lacks `wow64cpu=n` |
| `LoadLibrary` error 998, or `Exception frame is not in stack limits => unable to dispatch exception` | The cable's own `MVCI32.dll`. Use rMVCI |
| `Connection Error (S302-05)`, `Unable to Connect to VIM` | Cable not plugged in, or `[VIMDriver]` in `Env/IT3System.ini` and `Env/IT3UserCustom.ini` does not name an existing `PassThruSupport.04.04` key |
| `Library MFC42.DLL ... not found`, status `c0000135` | `winetricks mfc42` |
| `This package (jet40) does not work on a 64-bit installation` | `winetricks --force jet40`. It is the Access database engine, and 32-bit programs can use it |
| `The graphics driver is missing`, or vcredist returns 2 | Wine was started over ssh, without a desktop |
| vcredist fails although it runs on the desktop | It unpacks to the drive with the most free space. `z:` must point to a writable folder, not `/` |
| A .NET window at every start | Autostart entries of GTS DataSync. Step 3 removes them |
| The driver finds no port: `failed to open port COM3` | The cable was plugged in after the start. Restart Techstream.app |
| Techstream hangs | Open Techstream.app again and choose *Force restart* |

Logs: `~/techstream-wine/techstream.log`, and `j2534_*.log` in `prefix/drive_c/users/Public/Documents/Techstream/ErrorReport`,
which lists every driver call. Techstream deletes the old ones at the next start. They can contain your VIN.

## Speed

Techstream asks the car one thing at a time, so most of the waiting is the car answering, on Windows too. Two delays are not the car's,
and [`scripts/hold-port.pl`](scripts/hold-port.pl) removes most of them while Techstream runs. Measured with the real cable:

| | macOS default | With the helper |
|---|---|---|
| One question to the cable and its answer | 15.6 ms | 9.6 ms |
| Closing the driver, which Techstream does often | 520 ms | 12 ms |

- **The FT232R holds short replies back for 16 ms.** `ioctl(fd, IOSSDATALAT, &ms)` changes that. `ioss.h` says the value is in microseconds, but
  Apple's FTDI driver passes it to the chip as it is, in **milliseconds** and one byte long: 2 gives 9.6 ms, and 1000 gives 231 ms.
- **macOS takes about 510 ms to close a serial port**, but only for the last program that has it open. The helper keeps it open too.

Counted over one real 145-second session, this should save about 12 seconds. It has not been timed in a car yet.

## Tire-pressure sensor ID registration

With Mini-VCI cables this often ends in *"ID registration failed due to a communication error with the ECU while in initialization mode"*.
The request is 34 bytes long and has to be split into several CAN frames. The car's ECU asks for one frame at a time, but the cable's
firmware sends them all at once, and the ECU gives up. The XHorse Windows drivers 1.4.6 and 2.0.1 also hand the whole request to the
firmware, so the same thing is to be expected on Windows.

The [rMVCI fork](https://github.com/RuotongX/rmvci/tree/techstream-fixes) used here splits such requests on the computer and waits for the ECU.
Before you write new IDs, note the old ones from the Data List.

## How it fits together

- **Wine 11.23** (Gcenx's macOS build) runs the 32-bit Techstream in a 64-bit process, under Rosetta.
- **`wow64cpu.dll`** is Wine's own file plus CrossOver's workaround ([patch](patches/wow64cpu-rosetta.patch)). It is installed in the
  prefix only, because `wineboot` needs the original.
- **`MVCI32.dll`** is rMVCI, registered as a J2534 driver. It opens `COM3`, which the launcher links to `/dev/cu.usbserial-*`.
- Both DLLs are built from source by [GitHub Actions](.github/workflows/build.yml), and the scripts check their SHA-256.
  Build them yourself with `build/wow64cpu.sh` and `build/mvci32.sh`, then set `TSW_DLL_DIR`.
- `tools/rosetta_test.c` triggers the Rosetta bug on purpose: Wine's own DLL crashed 3 times out of 3, the patched one passed 5 out of 5.

**It will not last forever.** Apple keeps Rosetta for general apps through macOS 27. After that, this needs a Wine that runs on ARM natively.

## Credits and licences

- [FletcherD](https://github.com/FletcherD/rmvci) wrote rMVCI and [described](https://fletcher.cool/blog/rmvci/) how the cable works. `MVCI32.dll` is GPL-3.0.
- CodeWeavers wrote the Rosetta workaround (CW HACK 20760). `wow64cpu.dll` and the patch are LGPL-2.1-or-later, like Wine.
- [Gcenx](https://github.com/Gcenx/macOS_Wine_builds) builds Wine for macOS.
- [falcon35180/MVCI-J2534](https://github.com/falcon35180/MVCI-J2534) and [libMVCI](https://github.com/aselafernando/libMVCI) are other open drivers for this cable. They were not tested here.
- The scripts and texts in this repo are MIT. They were written with an AI agent and tested on real hardware as listed above.
