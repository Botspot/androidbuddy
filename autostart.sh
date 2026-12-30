#!/bin/bash

#this script is designed to run on boot (if enabled) to popup the interface when an android device is plugged in.
#it avoids using any sort of polling loop to do this, making it use zero resources on standby.

pid=""

#solve edge case: user logged out and back in, but this script from the old login is still running
# The old copy has outdated DISPLAY/WAYLAND_DISPLAY values, so scrcpy would open on a display that no longer exists.
# The newest login wins: stop older copies and their udevadm process. Any main.sh they launched is left alone.
for oldpid in $(pgrep -u "$UID" -fx "/bin/bash $0") ;do
  [ "$oldpid" == "$$" ] && continue
  echo "Stopping older autostart.sh process $oldpid"
  kill "$oldpid" $(pgrep -P "$oldpid" -x udevadm) 2>/dev/null
done

#solve edge case: android device present during boot
# udevadm monitor only catches new events. We check the current udev db for already connected devices.
if udevadm info --export-db | grep -q 'ID_SERIAL.*Android'; then
  echo "Android device already detected on startup"
  "$(dirname "$0")/main.sh" &
  pid=$!
fi

#each usb connection will spam multiple lines (3-5 depending on usb mode) - the first few can fail with adb not ready
#only one has to work (usually the 2nd one), and then subsequent lines are ignored to prevent duplicate scrcpy windows

udevadm monitor --environment | grep --line-buffered '^ID_SERIAL.*Android' | while read line ;do
  echo "androidbuddy autostart.sh: received $line"
  
  sleep 0.5
  if [ -z "$pid" ] || [ ! -f "/proc/$pid/status" ];then
    "$(dirname "$0")/main.sh" &
    pid=$!
  else
    echo ignoring line
  fi
  
done
