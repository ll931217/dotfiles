#!/usr/bin/env python3
"""Keep Fcitx5 candidates at the focused monitor's bottom-left on X11.

Requires python-xlib. Uses X events rather than polling; does not take focus.
"""

import fcntl
import os
from pathlib import Path

from Xlib import X, display, error


def main():
    runtime = Path(os.environ["XDG_RUNTIME_DIR"])
    with (runtime / "fcitx-candidate-position.lock").open("w") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return
        run()


def run():
    connection = display.Display()
    root = connection.screen().root
    active_atom = connection.intern_atom("_NET_ACTIVE_WINDOW")
    candidates = {}

    def discover(window):
        try:
            if window.get_wm_name() == "Fcitx5 Input Window" and (
                window.get_wm_class() == ("fcitx", "fcitx")
            ):
                candidates[window.id] = window
        except error.BadWindow:
            pass

    def reposition():
        try:
            prop = root.get_full_property(active_atom, X.AnyPropertyType)
            if prop is None or not prop.value[0]:
                return
            active = connection.create_resource_object("window", int(prop.value[0]))
            geometry = active.get_geometry()
            origin = root.translate_coords(active, 0, 0)
            monitors = root.xrandr_get_monitors(True).monitors
            if not monitors:
                return

            def overlap(monitor):
                width = max(
                    0,
                    min(origin.x + geometry.width, monitor.x + monitor.width_in_pixels)
                    - max(origin.x, monitor.x),
                )
                height = max(
                    0,
                    min(
                        origin.y + geometry.height, monitor.y + monitor.height_in_pixels
                    )
                    - max(origin.y, monitor.y),
                )
                return width * height

            monitor = max(monitors, key=overlap)
        except error.BadWindow:
            return
        for window in list(candidates.values()):
            try:
                if window.get_attributes().map_state != X.IsViewable:
                    continue
                geometry = window.get_geometry()
                x = monitor.x + min(
                    12, max(0, monitor.width_in_pixels - geometry.width)
                )
                y = monitor.y + max(0, monitor.height_in_pixels - geometry.height - 12)
                if (geometry.x, geometry.y) != (x, y):
                    window.configure(
                        x=x,
                        y=y,
                        stack_mode=X.Above,
                        onerror=error.CatchError(error.BadWindow),
                    )
            except error.BadWindow:
                candidates.pop(window.id, None)
        connection.flush()

    root.change_attributes(event_mask=X.SubstructureNotifyMask | X.PropertyChangeMask)
    for window in root.query_tree().children:
        discover(window)
    reposition()
    while True:
        event = connection.next_event()
        if event.type == X.MapNotify:
            discover(event.window)
            reposition()
        elif event.type == X.DestroyNotify:
            candidates.pop(event.window.id, None)
        elif (
            event.type == X.ConfigureNotify
            or event.type == X.PropertyNotify
            and event.atom == active_atom
        ):
            reposition()


if __name__ == "__main__":
    main()
