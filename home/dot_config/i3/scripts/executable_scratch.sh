#!/usr/bin/env bash
# Keep terminal and Spotify scratchpads mutually exclusive on the active output.
set -euo pipefail
terminal=st
prefix=default
extra=
instance=
spotify=false
while getopts "t:c:a:i:Sh" opt; do
  case $opt in
    t) terminal=$OPTARG ;;
    c) prefix=$OPTARG ;;
    a) extra=$OPTARG ;;
    i) instance=$OPTARG ;;
    S) spotify=true ;;
    *) echo "Usage: $0 [-t terminal] [-c prefix] [-i instance] [-a args] [-S]" >&2; exit 1 ;;
  esac
done
instance=${instance:-$prefix-scratchpad}
if $spotify; then instance=spotify; fi
[[ $instance =~ ^[a-zA-Z0-9_.-]+$ ]] || exit 2
exec 9>"${XDG_RUNTIME_DIR:-/run/user/$UID}/scratch-$instance.lock"
flock -n 9 || exit 0

window_id() {
  i3-msg -t get_tree | jq -er --arg inst "$instance" --argjson spotify "$spotify" '
    first(.. | objects | select(.window_properties?) | select(
      if $spotify then ((.window_properties.class // "") | ascii_downcase) == "spotify"
      else .window_properties.instance == $inst end
    ) | .id)'
}

if ! id=$(window_id); then
  timeout=5
  if $spotify; then
    timeout=30
    if ! pgrep -u "$UID" -x spotify >/dev/null; then spotify 9>&- & fi
  else
    case "$terminal" in
      alacritty) args=(--class "$instance,$instance") ;;
      kitty) args=(--class "$instance") ;;
      foot) args=(--app-id "$instance") ;;
      wezterm) args=(start --class "$instance") ;;
      ghostty) args=(--class="scratch.$instance" --x11-instance-name="$instance") ;;
      st) args=(-c "$instance" -n "$instance") ;;
      xterm) args=(-name "$instance" -class "$instance") ;;
      *) args=() ;;
    esac
    # Parse quoted arguments without evaluating shell expressions.
    mapfile -d '' -t extra_args < <(python3 -c '
import shlex, sys
for arg in shlex.split(sys.argv[1]):
    print(arg, end=chr(0))
' "$extra")
    "$terminal" "${args[@]}" "${extra_args[@]}" 9>&- &
  fi
  deadline=$((SECONDS + timeout))
  until id=$(window_id); do
    if (( SECONDS >= deadline )); then
      notify-send "Scratchpad unavailable" "$instance did not open"
      exit 1
    fi
    sleep 0.08
  done
fi

# Match only numeric IDs from i3. Titles and WM_CLASS come from applications.
hide=$(i3-msg -t get_tree | jq -r --argjson target "$id" '
  [.. | objects | select(.type? == "workspace" and .name != "__i3_scratch")
   | .. | objects | select(.window_properties? and .id != $target)
   | select(((.window_properties.instance // "") | endswith("-scratchpad"))
      or ((.window_properties.class // "") | ascii_downcase) == "spotify")
   | "[con_id=\(.id)] move scratchpad; "] | join("")')
i3-msg "${hide}[con_id=$id] scratchpad show, resize set 80 ppt 80 ppt, move position center"
