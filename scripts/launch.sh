#!/bin/bash
# Installed as Techstream.app/Contents/MacOS/run by 3-configure.sh. Maps the cable to COM3 and starts Techstream.
TSW_HOME="@TSW_HOME@"
. "$TSW_HOME/common.sh" || exit 1
ask() { osascript -e "button returned of (display dialog \"$1\" with title \"Techstream\" buttons {$2} default button $3 with icon caution)" 2>/dev/null; }

RUNNING="^C:.*(Techstream|MainMenu)\.exe"
if pgrep -f "$RUNNING" >/dev/null; then
  [ "$(ask "Techstream is already running. If it hangs, you can force it to quit and start again." '"Cancel","Force restart"' 1)" = "Force restart" ] || exit 0
  wineserver -k; sleep 2; pkill -9 -f "$RUNNING"; sleep 1
fi

# The cable is an FT232R whose USB name is "M-VCI". Its serial number ends the tty name.
SN=$(ioreg -r -c IOUSBHostDevice -n M-VCI -w0 | sed -n 's/.*"USB Serial Number" = "\(.*\)".*/\1/p' | head -1)
PORT="${TSW_PORT:-/dev/cu.usbserial-$SN}"
if [ -e "$PORT" ]; then
  ln -sfn "$PORT" "$WINEPREFIX/dosdevices/com3"
elif [ -z "$TSW_NO_CABLE" ]; then
  case "$(ask "No Mini-VCI cable found. Plug it in, then click Retry." '"Cancel","Open anyway","Retry"' 3)" in
    Retry) exec "$0";; "Open anyway") ;; *) exit 0;;
  esac
fi

wineserver -k 2>/dev/null; wineserver -w 2>/dev/null
# Put the Rosetta fix back if Wine restored its own copy.
cmp -s "$TSW_HOME/dll/wow64cpu.dll" "$SYS64/wow64cpu.dll" || cp "$TSW_HOME/dll/wow64cpu.dll" "$SYS64/wow64cpu.dll"
export WINEDLLOVERRIDES="mscoree,mshtml=;wow64cpu=n" WINEDEBUG="${TSW_WINEDEBUG:-err+all,fixme-all}"
export MVCI_PORT=COM3 RMVCI_LOG='C:\users\Public\Documents\Techstream\ErrorReport\rmvci_host.log'
[ -s "$TSW_HOME/techstream.log" ] && mv -f "$TSW_HOME/techstream.log" "$TSW_HOME/techstream.prev.log"
cd "$TS_ROOT/bin" || exit 1
SB=(sandbox-exec -D HOME="$HOME" -f "$TSW_HOME/techstream.sb"); [ -n "$TSW_NETWORK" ] && SB=()
# Runs until this process, which becomes caffeinate, ends.
[ -e "$PORT" ] && /usr/bin/perl "$TSW_HOME/hold-port.pl" "$PORT" $$ > "$TSW_HOME/hold-port.log" 2>&1 &
exec caffeinate -di "${SB[@]}" "$(command -v wine)" MainMenu.exe > "$TSW_HOME/techstream.log" 2>&1
