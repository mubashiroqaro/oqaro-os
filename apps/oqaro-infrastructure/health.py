#!/usr/bin/env python3
"""Read-only OQARO platform health probe; does not change system state."""
import json, shutil, subprocess, platform
def probe(command):
    if not shutil.which(command[0]): return {"available": False}
    r=subprocess.run(command, text=True, capture_output=True, check=False)
    return {"available": True, "ok": r.returncode == 0, "output": (r.stdout or r.stderr).strip()[:1200]}
def main():
    report={"platform":platform.platform(),"architecture":platform.machine(),
            "network_manager":probe(["nmcli","general","status"]),
            "libvirt":probe(["virsh","-c","qemu:///system","uri"]),
            "apparmor":probe(["aa-status"]),
            "firewall":probe(["ufw","status"]),
            "updates":probe(["apt-get","-s","upgrade"])}
    print(json.dumps(report, indent=2))
if __name__ == "__main__": main()
