#!/usr/bin/env bash
# Record the focused monitor, a selected region, or an explicit output/window.
set -euo pipefail
umask 077
state="${XDG_RUNTIME_DIR:-/run/user/$UID}/desktop-recording"
directory="$HOME/Videos/Screencasts"

recording() {
  [[ -r $state.pid ]] && read -r pid started < "$state.pid" &&
    [[ $pid =~ ^[0-9]+$ && -r /proc/$pid/stat ]] &&
    [[ $(awk '{print $22}' "/proc/$pid/stat") == "$started" ]] &&
    [[ $(<"/proc/$pid/comm") == ffmpeg ]]
}

activity() {
  if [[ -x "$HOME/.local/bin/desktop-shell" ]]; then
    "$HOME/.local/bin/desktop-shell" activity recording "$1" || true
  fi
}

notify() {
  notify-send -a "Screen Recorder" -i video-x-generic -t 3000 "$@" || true
}

case ${1:-} in
  status)
    if recording; then echo recording; else echo "not recording"; fi
    exit 0 ;;
  stop)
    if recording; then kill -TERM "$pid"; else echo "No recording in progress" >&2; exit 1; fi
    exit 0 ;;
  start) ;;
  *) echo "Usage: $0 start [region|output|window_id] | stop | status" >&2; exit 2 ;;
esac

exec 9>"$state.lock"
flock -n 9 || { notify "Already recording"; exit 1; }
mkdir -p "$directory"
target=${2:-}
if [[ -z $target ]]; then
  target=$(i3-msg -t get_workspaces | jq -er '.[] | select(.focused) | .output')
fi

if [[ $target == region ]]; then
  grab=(-select_region 1)
elif [[ $target =~ ^(0x[0-9a-fA-F]+|[0-9]+)$ ]]; then
  grab=(-window_id "$target")
else
  read -r w h x y < <(i3-msg -t get_outputs | jq -r --arg name "$target" '
    .[] | select(.active and .name == $name) | .rect | [.width,.height,.x,.y] | @tsv') ||
    { notify "Display unavailable" "$target"; exit 1; }
  grab=(-video_size "${w}x${h}" -grab_x "$x" -grab_y "$y")
fi
audio=()
if sink=$(pactl get-default-sink 2>/dev/null) && [[ -n $sink ]]; then
  audio=(-f pulse -i "$sink.monitor" -c:a aac)
fi

output="$directory/recording_$(date +%Y-%m-%d_%H-%M-%S_%N).mp4"
ffmpeg -nostdin -n -loglevel error -f x11grab -framerate 60 "${grab[@]}" -i "$DISPLAY" \
  "${audio[@]}" -vf 'pad=ceil(iw/2)*2:ceil(ih/2)*2' -c:v libx264 -preset ultrafast \
  -pix_fmt yuv420p "$output" 2>"$state.log" &
pid=$!
trap 'rm -f "$state.pid"; activity stop' EXIT
trap 'kill -TERM "$pid" 2>/dev/null || true' HUP INT TERM
printf '%s %s\n' "$pid" "$(awk '{print $22}' "/proc/$pid/stat")" > "$state.pid"
# FFmpeg creates the file only after region selection and input setup.
while kill -0 "$pid" 2>/dev/null && [[ ! -e $output ]]; do sleep 0.15; done
if [[ -e $output ]]; then
  activity start
  notify "Recording started" "$output"
fi
wait "$pid" || result=$?
if [[ ${result:-0} =~ ^(0|255)$ ]] && [[ -s $output ]] &&
    codecs=$(ffprobe -v error -show_entries stream=codec_name -of csv=p=0 "$output") &&
    grep -qx h264 <<< "$codecs" &&
    { (( ${#audio[@]} == 0 )) || grep -qx aac <<< "$codecs"; }; then
  notify "Recording saved" "$output"
else
  notify "Recording failed or cancelled" "See $state.log"
  exit 1
fi
