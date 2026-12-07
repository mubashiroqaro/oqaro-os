#!/usr/bin/env python3
"""OQARO Package Manager front-end. Debian APT remains the trusted package backend."""
import argparse
import shutil
import subprocess
import sys

def run(argv):
    return subprocess.run(argv, check=False).returncode

def main():
    parser = argparse.ArgumentParser(prog="opm", description="OQARO Package Manager")
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("version")
    sub.add_parser("refresh")
    for name in ("search", "info", "install", "remove"):
        p = sub.add_parser(name)
        p.add_argument("package")
    sub.add_parser("upgrade")
    args = parser.parse_args()
    if args.command == "version":
        print("OPM 0.1.0 (APT backend; signed Debian repositories)")
        return 0
    if not shutil.which("apt-cache") or not shutil.which("apt-get"):
        print("APT is not available on this system", file=sys.stderr); return 2
    if args.command == "search":
        return run(["apt-cache", "search", args.package])
    if args.command == "info":
        return run(["apt-cache", "show", args.package])
    if args.command == "refresh":
        return run(["pkexec", "apt-get", "update"])
    if args.command == "install":
        return run(["pkexec", "apt-get", "install", "--no-install-recommends", args.package])
    if args.command == "remove":
        return run(["pkexec", "apt-get", "remove", args.package])
    if args.command == "upgrade":
        print("Review the package transaction before confirming in the OQARO Update application.")
        return run(["pkexec", "apt-get", "upgrade"])
    return 2

if __name__ == "__main__":
    raise SystemExit(main())
