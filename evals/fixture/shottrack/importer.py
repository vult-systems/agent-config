"""Imports finished renders into the shot database."""
import os
import time


def scan_once(folder, known):
    """Return render files in folder that are not in known."""
    new = []
    for name in sorted(os.listdir(folder)):
        if name.endswith(".exr") and name not in known:
            new.append(name)
    return new


def poll_forever(folder, on_new, interval=5.0):
    """Poll folder every interval seconds and call on_new for each new render."""
    known = set()
    while True:
        for name in scan_once(folder, known):
            known.add(name)
            on_new(os.path.join(folder, name))
        time.sleep(interval)
