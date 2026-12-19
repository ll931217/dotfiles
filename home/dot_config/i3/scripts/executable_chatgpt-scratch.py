#!/usr/bin/env python3
"""Toggle ChatGPT on the focused monitor, retaining the running chat."""

import fcntl
import os
from pathlib import Path
import subprocess
import time

import i3ipc


def command(i3, text):
    for reply in i3.command(text):
        if not reply.success:
            raise RuntimeError(reply.error)


def find_window(i3):
    return next(
        (node for node in i3.get_tree().leaves()
         if (node.window_class or "").lower() == "chatgpt"),
        None,
    )


def toggle():
    i3 = i3ipc.Connection()
    window = find_window(i3)
    if window is None:
        subprocess.Popen(
            ["chatgpt"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
            start_new_session=True,
        )
        deadline = time.monotonic() + 30
        while window is None and time.monotonic() < deadline:
            time.sleep(0.1)
            window = find_window(i3)
        if window is None:
            raise RuntimeError("ChatGPT did not create a window within 30 seconds")

    workspace = next(ws for ws in i3.get_workspaces() if ws.focused)
    selector = f"[con_id={window.id}]"
    if window.workspace().name == workspace.name:
        command(i3, f"{selector} move scratchpad")
        return

    command(i3, f"{selector} floating enable, border pixel 2, move scratchpad")
    command(i3, f"{selector} scratchpad show")
    width = int(workspace.rect.width * 0.9)
    height = int(workspace.rect.height * 0.65)
    x = workspace.rect.x + (workspace.rect.width - width) // 2
    y = workspace.rect.y + (workspace.rect.height - height) // 2
    command(i3, f"{selector} resize set {width} px {height} px, move position {x} px {y} px")


if __name__ == "__main__":
    runtime = Path(os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}"))
    with (runtime / "chatgpt-scratch.lock").open("a") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            raise SystemExit(0)
        toggle()
