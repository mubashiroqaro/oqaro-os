#!/usr/bin/python3
"""Small, safe KDE virtual-desktop controller using qdbus."""
import shutil, subprocess, sys

def qdbus():
    for name in ("qdbus6", "qdbus"):
        path = shutil.which(name)
        if path: return path
    raise SystemExit("KDE D-Bus CLI not found. Install qdbus-qt6 or qdbus.")

def call(*args):
    return subprocess.run([qdbus(), *args], text=True, capture_output=True, check=False)

service="org.kde.KWin"
path="/KWin"
iface="org.kde.KWin"
if len(sys.argv) == 1 or sys.argv[1] == "status":
    for method in ("numberOfDesktops", "currentDesktop"):
        r=call(service,path,iface+"."+method)
        print(f"{method}: {r.stdout.strip() if r.returncode == 0 else 'unavailable'}")
elif sys.argv[1] == "count" and len(sys.argv)==3:
    try: n=int(sys.argv[2])
    except ValueError: raise SystemExit("Count must be an integer")
    if not 1 <= n <= 16: raise SystemExit("Choose between 1 and 16 desktops")
    r=call(service,path,iface+".setNumberOfDesktops",str(n))
    if r.returncode: raise SystemExit(r.stderr.strip() or "KWin rejected the request")
elif sys.argv[1] == "switch" and len(sys.argv)==3:
    try: n=int(sys.argv[2])
    except ValueError: raise SystemExit("Desktop number must be an integer")
    if not 1 <= n <= 16: raise SystemExit("Choose desktop 1–16")
    r=call(service,path,iface+".setCurrentDesktop",str(n))
    if r.returncode: raise SystemExit(r.stderr.strip() or "KWin rejected the request")
else:
    raise SystemExit("Usage: oqaro-desktops [status|count N|switch N]")
