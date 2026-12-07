#!/usr/bin/env python3
"""Safe libvirt VM lifecycle front-end; VM creation/storage policy remains explicit."""
import argparse
import shutil
import subprocess
import sys

def main():
    p = argparse.ArgumentParser(prog="oqaro-vm", description="OQARO Virtual Machine Manager")
    s = p.add_subparsers(dest="action", required=True)
    s.add_parser("list")
    for action in ("start", "shutdown", "reboot", "force-stop", "console", "details"):
        q = s.add_parser(action); q.add_argument("name")
    p.add_argument("--uri", default="qemu:///system", help="libvirt connection URI")
    a = p.parse_args()
    if not shutil.which("virsh"):
        print("libvirt client is not installed. Install qemu-system and libvirt first.", file=sys.stderr); return 2
    commands = {"list":["list","--all"], "start":["start"], "shutdown":["shutdown"],
                "reboot":["reboot"], "force-stop":["destroy"], "console":["console"],
                "details":["dominfo"]}
    argv = ["virsh", "-c", a.uri, *commands[a.action]]
    if a.action != "list": argv.append(a.name)
    return subprocess.run(argv, check=False).returncode

if __name__ == "__main__":
    raise SystemExit(main())
