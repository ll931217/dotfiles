#!/usr/bin/env bash
# Exercise the portal contract without opening windows or touching real files.
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
picker=$root/home/dot_local/bin/executable_yazi-file-picker
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
mkdir -p "$work/bin" "$work/tmp" "$work/folder with spaces"
export TMPDIR=$work/tmp
export MOCK_LOG=$work/argv MOCK_SELECTION=$work/selection MOCK_CWD=$work/cwd
export MOCK_FAIL=0 MOCK_YAZI_FAIL=0
cat > "$work/bin/st" <<'MOCK'
#!/bin/bash
printf '%s\0' "$@" > "$MOCK_LOG"
[[ $MOCK_FAIL == 0 ]] || exit 17
for arg in "$@"; do
    if [[ $arg == --save-in-terminal ]]; then
        while [[ $1 != -e ]]; do shift; done
        shift
        exec "$@"
    fi
done
for arg in "$@"; do
    case $arg in
        --chooser-file=*) [[ ! -f $MOCK_SELECTION ]] || cp -- "$MOCK_SELECTION" "${arg#*=}" ;;
        --cwd-file=*) [[ ! -f $MOCK_CWD ]] || cp -- "$MOCK_CWD" "${arg#*=}" ;;
    esac
done
exit 0
MOCK
cat > "$work/bin/yazi" <<'MOCK'
#!/bin/bash
[[ $MOCK_YAZI_FAIL == 0 ]] || exit 19
for arg in "$@"; do
    case $arg in
        --cwd-file=*) [[ ! -f $MOCK_CWD ]] || cp -- "$MOCK_CWD" "${arg#*=}" ;;
    esac
done
exit 0
MOCK
chmod +x "$work/bin/st" "$work/bin/yazi"
export PATH=$work/bin:$PATH
first="$work/a 'quoted' \"file\" \$(touch INJECTED) \`echo nope\`.txt"
second="$work/second file.txt"
touch -- "$first" "$second"
printf '%s\n' "$first" "$second" > "$MOCK_SELECTION"
bash "$picker" 0 0 0 "$first" "$work/result" 0
[[ $(cat "$work/result") == "$first" ]]
mapfile -d '' -t argv < "$MOCK_LOG"
[[ ${argv[0]} == -c && ${argv[1]} == yazi-file-picker ]]
[[ ${argv[-1]} == "$first" && ${argv[-2]} == -- ]]
[[ ! -e INJECTED ]]
bash "$picker" 1 0 0 "$work" "$work/result" 0
cmp "$MOCK_SELECTION" "$work/result"

# File cancellation clears any stale result, including when cwd is available.
rm "$MOCK_SELECTION"
printf '%s\n' "$work" > "$MOCK_CWD"
bash "$picker" 0 0 0 "$work" "$work/result" 0
[[ ! -s $work/result ]]
# Directory q accepts cwd; Shift+Q writes neither file and cancels.
bash "$picker" 0 1 0 "$work" "$work/result" 0
cmp "$MOCK_CWD" "$work/result"
rm "$MOCK_CWD"
bash "$picker" 0 1 0 "$work" "$work/result" 0
[[ ! -s $work/result ]]
# Only directories survive directory mode, even when Yazi selected files too.
printf '%s\n' "$first" "$work/folder with spaces" "$work" > "$MOCK_SELECTION"
bash "$picker" 0 1 0 "$work" "$work/result" 0
[[ $(cat "$work/result") == "$work/folder with spaces" ]]
bash "$picker" 1 1 0 "$work" "$work/result" 0
printf '%s\n' "$work/folder with spaces" "$work" > "$work/expected"
cmp "$work/expected" "$work/result"
# Save chooses a directory in Yazi, then a new filename without creating it.
printf '%s' "$work/folder with spaces" > "$MOCK_CWD"
printf 'new file.txt\n' | bash "$picker" 0 0 1 "$work/new file.txt" "$work/result" 0 >/dev/null
[[ $(cat "$work/result") == "$work/folder with spaces/new file.txt" ]]
[[ ! -e "$work/folder with spaces/new file.txt" ]]
mapfile -d '' -t argv < "$MOCK_LOG"
[[ ${argv[5]} == bash && ${argv[7]} == --save-in-terminal ]]
# Literal shell metacharacters remain part of the filename.
printf '%s\n' "$(basename -- "$first")" | bash "$picker" 0 0 1 "$first" "$work/result" 0 >/dev/null
[[ $(cat "$work/result") == "$work/folder with spaces/$(basename -- "$first")" ]]
[[ ! -e INJECTED ]]
# Yazi cancellation and EOF at the filename prompt clear stale output.
rm "$MOCK_CWD"
bash "$picker" 0 0 1 "$first" "$work/result" 0 </dev/null >/dev/null
[[ ! -s $work/result ]]
printf '%s\n' "$work" > "$MOCK_CWD"
bash "$picker" 0 0 1 "$first" "$work/result" 0 </dev/null >/dev/null
[[ ! -s $work/result ]]
# Overwrite requires explicit approval and never modifies the target itself.
printf '%s\n' "$(basename -- "$first")" n 'different.txt' | bash "$picker" 0 0 1 "$first" "$work/result" 0 >/dev/null
[[ $(cat "$work/result") == "$work/different.txt" ]]
printf '%s\n' "$(basename -- "$first")" y | bash "$picker" 0 0 1 "$first" "$work/result" 0 >/dev/null
[[ $(cat "$work/result") == "$first" && -f $first ]]
# Invalid names and existing directories cannot become save targets.
printf '%s\n' '' .. ../escape 'folder with spaces' valid.txt | bash "$picker" 0 0 1 "$first" "$work/result" 0 >/dev/null
[[ $(cat "$work/result") == "$work/valid.txt" ]]
if MOCK_YAZI_FAIL=1 bash "$picker" 0 0 1 "$first" "$work/result" 0 </dev/null >/dev/null; then
    printf 'Yazi failure was ignored\n' >&2
    exit 1
else
    [[ $? == 19 ]]
fi
[[ ! -s $work/result ]]
export MOCK_FAIL=1
if bash "$picker" 0 0 0 "$work" "$work/result" 0; then
    printf 'Terminal failure was ignored\n' >&2
    exit 1
fi
[[ ! -s $work/result ]]
[[ -z $(find "$TMPDIR" -mindepth 1 -print -quit) ]]
[[ -z $(find "$work" -name '.yazi-file-picker.*' -print -quit) ]]
printf 'preserve\n' > "$work/protected"
ln -s "$work/protected" "$work/symlink"
if bash "$picker" 0 0 0 "$work" "$work/symlink" 0 2>/dev/null; then
    printf 'Unsafe output symlink was accepted\n' >&2
    exit 1
fi
[[ $(cat "$work/protected") == preserve ]]
printf 'Yazi file picker contract checks passed.\n'
