#!/usr/bin/env bash
# SnapPager capture daemon: watches KWin's current-virtual-desktop signal and
# screenshots each desktop as you land on it, into ~/.cache/deskpager/<id>.png.
# Requires: KDE Plasma 6 (Wayland), spectacle, qdbus, busctl.
set -euo pipefail

cache="$HOME/.cache/deskpager"
mkdir -p "$cache"

current() {
  qdbus org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.current
}

# spectacle photographs whatever is on screen NOW, so only save the shot if we
# are still on the desktop it was queued for — during a fast multi-desktop
# swipe the pending captures for the desktops flown past would otherwise all
# record the final landing desktop, putting wrong/duplicate images on tiles.
capture() {
  sleep 0.5 # let the switch animation finish
  [[ "$(current)" == "$1" ]] || return 0
  spectacle -b -n -f -o "$cache/$1.png.tmp" >/dev/null 2>&1 || return 0
  if [[ "$(current)" == "$1" ]]; then
    mv "$cache/$1.png.tmp" "$cache/$1.png"
  else
    rm -f "$cache/$1.png.tmp" # moved on mid-shot; frame is suspect
  fi
}

capture "$(current)" &

want_id=0
busctl --user monitor org.kde.KWin 2>/dev/null | while IFS= read -r line; do
  if [[ "$line" == *"Member=currentChanged"* ]]; then
    want_id=1
  elif [[ "$want_id" == 1 && "$line" =~ STRING\ \"([a-f0-9-]+)\" ]]; then
    want_id=0
    capture "${BASH_REMATCH[1]}" &
  fi
done
