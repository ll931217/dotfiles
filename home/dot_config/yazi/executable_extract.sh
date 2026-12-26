#!/usr/bin/env bash
set -eu
shopt -s nocasematch

stage=
cleanup() {
    if [[ -n $stage ]]; then
        rm -rf -- "$stage"
    fi
}
trap cleanup EXIT
trap 'exit 130' INT TERM HUP

extract() {
    local file=$1 name stem target parent tarball=false
    [[ $file == /* ]] || file=$PWD/$file
    parent=${file%/*}
    name=${file##*/}
    stem=${name%.*}
    case $name in
        *.tar.gz|*.tar.bz2|*.tar.xz|*.tar.zst|*.tar.lzma|*.tar.lz4|*.tar.lz)
            stem=${stem%.*}
            tarball=true ;;
        *.tar|*.tgz|*.tbz|*.tbz2|*.txz|*.tzst|*.tlz) tarball=true ;;
    esac
    [[ -n $stem ]] || stem=$name
    target=$parent/$stem
    if [[ -e $target || -L $target ]]; then
        printf 'Already exists: %q. Skipping extraction.\n' "$target" >&2
        return 1
    fi

    stage=$(mktemp -d "$parent/.yazi-extract.XXXXXXXX") || return 1
    if [[ $tarball == true ]]; then
        bsdtar -xf "$file" -C "$stage" || return 1
    else
        7z x -spd -aos "-o$stage" -- "$file" || return 1
    fi
    mv -T --update=none-fail -- "$stage" "$target" || return 1
    stage=
}

for archive in "$@"; do
    if ! extract "$archive"; then
        cleanup
        stage=
        printf 'Extraction failed for %q. Press Enter to return to Yazi.' "$archive" >&2
        read -r _ || true
        exit 1
    fi
done
