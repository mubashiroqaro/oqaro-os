#!/usr/bin/python3
"""OQARO Diagnostics: read-only system and hardware overview."""
import os, platform, shutil, subprocess
import gi

gi.require_version("Gtk", "4.0")
from gi.repository import Gtk, Gio


def output(command):
    if not shutil.which(command[0]):
        return "Not available"
    try:
        result = subprocess.run(command, text=True, capture_output=True, timeout=5)
        return (result.stdout or result.stderr).strip() or "No information reported"
    except (OSError, subprocess.TimeoutExpired) as error:
        return str(error)


class Diagnostics(Gtk.Application):
    def __init__(self):
        super().__init__(application_id="com.oqaro.Diagnostics", flags=Gio.ApplicationFlags.DEFAULT_FLAGS)

    def do_activate(self):
        window = Gtk.ApplicationWindow(application=self, title="OQARO Diagnostics")
        window.set_default_size(720, 560)
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        box.set_margin_top(22); box.set_margin_bottom(22); box.set_margin_start(22); box.set_margin_end(22)
        title = Gtk.Label(label="System Diagnostics", xalign=0); title.add_css_class("title-1"); box.append(title)
        note = Gtk.Label(label="Read-only overview of this computer. No changes are made to your system.", xalign=0, wrap=True); note.add_css_class("dim-label"); box.append(note)
        facts = [
            ("Operating system", output(["sh", "-c", ". /etc/os-release 2>/dev/null; printf '%s %s' \"${PRETTY_NAME:-Linux}\" \"${VERSION_ID:-}\""])),
            ("Kernel", platform.release()), ("Architecture", platform.machine()),
            ("Processor", output(["sh", "-c", "grep -m1 'model name' /proc/cpuinfo | cut -d: -f2- | sed 's/^ //' || uname -m"])),
            ("Memory", output(["sh", "-c", "free -h | awk 'NR==2 {print $3 \" used / \" $2 \" total\"}'"])),
            ("Root storage", output(["sh", "-c", "df -h / | awk 'NR==2 {print $3 \" used / \" $2 \" total · \" $5 \" used\"}'"])),
            ("Graphics", output(["sh", "-c", "lspci 2>/dev/null | grep -Ei 'VGA|3D|Display' | head -4"])),
            ("Network", output(["sh", "-c", "ip -brief address 2>/dev/null | head -8"])),
        ]
        for label, value in facts:
            row = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=3)
            name = Gtk.Label(label=label, xalign=0); name.add_css_class("heading"); row.append(name)
            val = Gtk.Label(label=value or "Not reported", xalign=0, wrap=True); val.add_css_class("dim-label"); row.append(val)
            row.set_margin_top(4); row.set_margin_bottom(4); box.append(row)
        scroll = Gtk.ScrolledWindow(); scroll.set_child(box); window.set_child(scroll); window.present()


Diagnostics().run()
