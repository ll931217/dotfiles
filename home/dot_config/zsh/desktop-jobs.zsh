# Send only the job category, shell PID and completion status. No argv or paths.
autoload -Uz add-zsh-hook

function _desktop_job_started() {
  emulate -L zsh
  [[ -S ${XDG_RUNTIME_DIR:-}/desktop-shell/events && -z ${SSH_CONNECTION:-} ]] || return 0
  local -a words
  words=( "${(@z)1}" )
  local program=${words[1]:t}
  [[ ${words[-1]} != '&' ]] || return 0
  case $program in
    make|gmake|ninja|meson|gradle|gradlew|mvn|mvnw|xcodebuild) typeset -g _desktop_kind=build ;;
    cargo|go|blood|cmake|npm|pnpm|yarn|bun|docker)
      [[ " ${words[*]} " == *' build '* || ${words[2]} == --build ]] || return 0
      typeset -g _desktop_kind=build ;;
    cp|mv|rsync|scp|rclone|dd|curl|wget) typeset -g _desktop_kind=transfer ;;
    *) return 0 ;;
  esac
  "$HOME/.local/bin/desktop-shell" activity job "$_desktop_kind" "$$" start 2>/dev/null || unset _desktop_kind
  return 0
}

function _desktop_job_finished() {
  local result=$?
  [[ -n ${_desktop_kind:-} ]] || return 0
  "$HOME/.local/bin/desktop-shell" activity job "$_desktop_kind" "$$" "$result" 2>/dev/null
  unset _desktop_kind
  return 0
}

add-zsh-hook preexec _desktop_job_started
add-zsh-hook precmd _desktop_job_finished
add-zsh-hook zshexit _desktop_job_finished
