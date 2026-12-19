#!/usr/bin/env bash

# Ignore repeated key presses while an earlier launch is still waiting.
exec 9>"${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/spotify-scratch.lock"
flock -n 9 || exit 0

POLYBAR_H=40
WIN_SCALE=0.8 # 80% of screen size

focused_output=$(i3-msg -t get_workspaces | python3 -c "
import json,sys
ws=json.load(sys.stdin)
print(next(w for w in ws if w['focused'])['output'])
")

read -r ow oh ox oy < <(xrandr --query | awk -v out="$focused_output" '
  $1==out && /connected/ {
    match($0, /([0-9]+)x([0-9]+)\+([0-9]+)\+([0-9]+)/, a)
    print a[1], a[2], a[3], a[4]; exit
  }
')

WIN_W=$(echo "$ow $WIN_SCALE" | awk '{printf "%d", $1 * $2}')
WIN_H=$(echo "$oh $WIN_SCALE" | awk '{printf "%d", $1 * $2}')

px=$((ox + (ow - WIN_W) / 2))
py=$((oy + POLYBAR_H + (oh - POLYBAR_H - WIN_H) / 2))

# A process can exist long before i3 has a usable window.
spotify_window() {
  i3-msg -t get_tree | jq -er '
    first(.. | objects | select(
      (.window_properties.class? // "") | test("^spotify$"; "i")
    ) | .id)
  '
}

if ! window_id=$(spotify_window); then
  if ! pgrep -u "$(id -u)" -x spotify >/dev/null; then
    spotify 9>&- &
  fi

  deadline=$((SECONDS + 30))
  until window_id=$(spotify_window); do
    if (( SECONDS >= deadline )); then
      message="Spotify did not create a window within 30 seconds."
      printf '%s\n' "$message" >&2
      if command -v notify-send >/dev/null; then
        notify-send "Spotify scratchpad" "$message"
      fi
      exit 1
    fi
    sleep 0.1
  done
fi

i3-msg "[con_id=$window_id] scratchpad show; \
        [con_id=$window_id] resize set $WIN_W $WIN_H; \
        [con_id=$window_id] move position $px $py"
