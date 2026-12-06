#!/usr/bin/python3
"""Lock the current graphical session using the desktop session manager."""
import shutil, subprocess, sys

candidates = [
    ["loginctl", "lock-session"],
    ["qdbus", "org.freedesktop.ScreenSaver", "/ScreenSaver", "Lock"],
    ["qdbus6", "org.freedesktop.ScreenSaver", "/ScreenSaver", "Lock"],
]
for command in candidates:
    if shutil.which(command[0]):
        result = subprocess.run(command, check=False)
        if result.returncode == 0:
            sys.exit(0)
print("No supported session-lock command was found. Install systemd-logind or a Freedesktop screen saver.", file=sys.stderr)
sys.exit(1)
