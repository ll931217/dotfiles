#!/usr/bin/env python3
"""Handle media keys through PipeWire and the active display backlight."""

import argparse
import importlib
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


def dim_output(focused: str, action: str) -> int:
    # Scale all three existing colour ramps together, including Vein night light.
    # A powered-down DP monitor can still have an active NVIDIA CRTC.
    display = importlib.import_module("Xlib.display")
    errors = importlib.import_module("Xlib.error")
    connection = display.Display()
    try:
        resources = connection.screen().root.xrandr_get_screen_resources_current()
        for output in resources.outputs:
            info = connection.xrandr_get_output_info(output, resources.config_timestamp)
            if info.name != focused or not info.crtc:
                continue
            gamma = connection.xrandr_get_crtc_gamma(info.crtc)
            channels = gamma.red, gamma.green, gamma.blue
            peak = max(max(channel) for channel in channels)
            if peak == 0:
                raise OSError("No active gamma curve")
            current = round(peak * 100 / 65535)
            percent = max(25, min(100, current + (5 if action == "up" else -5)))
            gain = 65535 * percent / (100 * peak)
            ramps = [
                [round(sample * gain) for sample in channel] for channel in channels
            ]
            connection.xrandr_set_crtc_gamma(info.crtc, len(gamma.red), *ramps)
            actual = connection.xrandr_get_crtc_gamma(info.crtc)
            applied = max(
                max(channel) for channel in (actual.red, actual.green, actual.blue)
            )
            if abs(round(applied * 100 / 65535) - percent) > 1:
                raise OSError("Display refused software brightness")
            return percent
        raise OSError("No active output")
    except (errors.XError, errors.ConnectionClosedError) as exc:
        raise OSError("RandR unavailable") from exc
    finally:
        connection.close()


def brightness(action: str) -> tuple[int, str]:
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
            return round(current * 100 / maximum), "Brightness"
        except subprocess.CalledProcessError:
            pass
    focused = next(
        ws["output"]
        for ws in json.loads(run("i3-msg", "-t", "get_workspaces"))
        if ws["focused"]
    )
    # i3 starts before the interactive shell adds user binaries to PATH.
    local = os.path.expanduser("~/.local/bin/ddcutil")
    utility = shutil.which("ddcutil") or shutil.which(local)
    if utility and any(name.startswith("i2c-") for name in os.listdir("/dev")):
        try:
            return ddc(focused, action, utility), "Brightness"
        except (
            OSError,
            subprocess.SubprocessError,
            StopIteration,
            ValueError,
            IndexError,
            ZeroDivisionError,
        ):
            pass
    return dim_output(focused, action), "Software brightness"


def ddc(focused: str, action: str, utility: str = "ddcutil") -> int:
    outputs = re.split(r"\n(?=\S)", run("xrandr", "--props"))
    section = next(
        block for block in outputs if block.startswith(focused + " connected")
    )
    edid = re.search(r"EDID:\s*\n((?:[ \t]+[\da-fA-F]{32}\n){8})", section + "\n")
    if not edid:
        raise OSError("No display EDID")
    panel = "".join(edid[1].split())[:256]
    cmd = (utility, "--edid", panel)
    # Check support before writing, so a failed read cannot dim twice.
    fields = run(*cmd, "--terse", "getvcp", "10").split()
    current, maximum = int(fields[3]), int(fields[4])
    if maximum <= 0 or not 0 <= current <= maximum:
        raise ValueError("Invalid DDC brightness range")
    step = max(1, round(maximum * 0.05))
    target = max(0, min(maximum, current + (step if action == "up" else -step)))
    run(*cmd, "setvcp", "10", str(target))
    return round(target * 100 / maximum)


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
            percent, title = brightness(args.action)
            muted = False
        else:
            percent, muted = audio(args.action, args.control == "microphone")
        label = "Muted" if muted else f"{percent}%"
        notify.extend(["-h", f"int:value:{0 if muted else min(100, percent)}"])
    except (
        ImportError,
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
