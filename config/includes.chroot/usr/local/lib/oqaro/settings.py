#!/usr/bin/python3
"""OQARO Settings hub; delegates hardware-specific controls to KDE's maintained modules."""
import subprocess
import gi
gi.require_version("Gtk", "4.0")
from gi.repository import Gtk, Gio

PANELS = [
    ("Appearance", "Wallpaper, colours, fonts and desktop behaviour", ["systemsettings"]),
    ("Display", "Resolution, scaling and multiple displays", ["systemsettings"]),
    ("Network", "Wi-Fi, Ethernet, VPN and connections", ["systemsettings"]),
    ("Bluetooth", "Pair keyboards, headphones and other devices", ["bluedevil-wizard"]),
    ("Sound", "Output, input and volume controls", ["systemsettings"]),
    ("Users", "Manage local user accounts", ["systemsettings"]),
    ("Printers", "Add and manage printers", ["system-config-printer"]),
    ("System information", "Inspect hardware and OS details", ["kinfocenter"]),
]

class Settings(Gtk.Application):
    def __init__(self):
        super().__init__(application_id="com.oqaro.Settings", flags=Gio.ApplicationFlags.DEFAULT_FLAGS)
    def do_activate(self):
        win = Gtk.ApplicationWindow(application=self, title="OQARO Settings"); win.set_default_size(720, 620)
        outer = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        outer.set_margin_top(26); outer.set_margin_bottom(24); outer.set_margin_start(28); outer.set_margin_end(28); win.set_child(outer)
        heading = Gtk.Label(label="Settings"); heading.add_css_class("title-1"); heading.set_xalign(0); outer.append(heading)
        sub = Gtk.Label(label="Configure your OQARO workspace and connected devices."); sub.set_xalign(0); sub.add_css_class("dim-label"); outer.append(sub)
        for name, detail, command in PANELS:
            row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=12); row.add_css_class("card")
            labels = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=3); labels.set_hexpand(True)
            title = Gtk.Label(label=name); title.set_xalign(0); title.add_css_class("heading")
            note = Gtk.Label(label=detail); note.set_xalign(0); note.add_css_class("dim-label")
            labels.append(title); labels.append(note); row.append(labels)
            button = Gtk.Button(label="Open"); button.connect("clicked", lambda _b, cmd=command: subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)); row.append(button)
            outer.append(row)
        win.present()

if __name__ == "__main__":
    Settings().run()
