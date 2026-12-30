#!/usr/bin/env python3
"""Handle media keys through PipeWire and the active display backlight."""

import argparse
import json
import os
import re
import shutil
import subprocess


def run(*args: str) -> str:
    return subprocess.check_output(
        args, text=True, timeout=4, env={**os.environ, "LC_ALL": "C"}
    ).strip()


def audio(action: str, microphone: bool) -> tuple[int, bool]:
    node = "@DEFAULT_AUDIO_SOURCE@" if microphone else "@DEFAULT_AUDIO_SINK@"
    if action == "mute":
        run("wpctl", "set-mute", node, "toggle")
    else:
        run(
            "wpctl",
            "set-volume",
            "--limit",
            "1.0",
            node,
            "5%+" if action == "up" else "5%-",
        )
    state = run("wpctl", "get-volume", node)
    return round(float(state.split()[1]) * 100), "[MUTED]" in state


def brightness(action: str) -> int:
    if shutil.which("brightnessctl"):
        try:
            run(
                "brightnessctl",
                "-c",
                "backlight",
                "-n",
                "set",
                "+5%" if action == "up" else "5%-",
            )
            current = int(run("brightnessctl", "-c", "backlight", "get"))
            maximum = int(run("brightnessctl", "-c", "backlight", "max"))
            return round(current * 100 / maximum)
        except subprocess.CalledProcessError:
            pass
    # Choose a display only when ddcutil can identify it unambiguously.
    if not shutil.which("ddcutil"):
        raise OSError("No backlight utility")
    focused = next(
        ws["output"]
        for ws in json.loads(run("i3-msg", "-t", "get_workspaces"))
        if ws["focused"]
    )
    outputs = re.split(r"\n(?=\S)", run("xrandr", "--props"))
    section = next(
        block for block in outputs if block.startswith(focused + " connected")
    )
    edid = re.search(r"EDID:\s*\n((?:[ \t]+[\da-fA-F]{32}\n){8})", section + "\n")
    if not edid:
        raise OSError("No display EDID")
    panel = "".join(edid[1].split())[:256]
    cmd = ("ddcutil", "--edid", panel)
    run(*cmd, "setvcp", "10", "+" if action == "up" else "-", "5")
    fields = run(*cmd, "--terse", "getvcp", "10").split()
    return round(int(fields[3]) * 100 / int(fields[4]))


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("control", choices=["volume", "microphone", "brightness"])
    parser.add_argument("action", choices=["up", "down", "mute"])
    args = parser.parse_args()
    title = args.control.title()
    notify = [
        "notify-send",
        "-a",
        "desktop-osd",
        "-t",
        "1500",
        "-h",
        f"string:x-dunst-stack-tag:{args.control}",
    ]
    try:
        if args.control == "brightness":
            if args.action == "mute":
                parser.error("brightness requires up or down")
            percent, muted = brightness(args.action), False
        else:
            percent, muted = audio(args.action, args.control == "microphone")
        label = "Muted" if muted else f"{percent}%"
        notify.extend(["-h", f"int:value:{0 if muted else min(100, percent)}"])
    except (
        OSError,
        subprocess.SubprocessError,
        ValueError,
        IndexError,
        ZeroDivisionError,
        StopIteration,
    ):
        label = (
            "Use monitor controls"
            if args.control == "brightness"
            else "Audio device unavailable"
        )
    run(*notify, title, label)


if __name__ == "__main__":
    main()
