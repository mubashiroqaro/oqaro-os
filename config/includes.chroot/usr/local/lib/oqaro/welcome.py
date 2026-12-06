#!/usr/bin/python3
"""OQARO first-run welcome application."""
import subprocess
import gi
gi.require_version("Gtk", "4.0")
from gi.repository import Gtk, Gio

class Welcome(Gtk.Application):
    def __init__(self):
        super().__init__(application_id="com.oqaro.Welcome", flags=Gio.ApplicationFlags.DEFAULT_FLAGS)
    def do_activate(self):
        win = Gtk.ApplicationWindow(application=self, title="Welcome to OQARO OS")
        win.set_default_size(760, 560)
        root = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=16)
        root.set_margin_top(30); root.set_margin_bottom(26); root.set_margin_start(34); root.set_margin_end(34)
        win.set_child(root)
        for value, style in [("OQARO", "title-1"), ("A new way to work.", "title-2")]:
            label = Gtk.Label(label=value); label.set_xalign(0); label.add_css_class(style); root.append(label)
        intro = Gtk.Label(label="Your desktop is ready. Explore your system, customise your workspace and build with OQARO.")
        intro.set_wrap(True); intro.set_xalign(0); intro.add_css_class("dim-label"); root.append(intro)
        actions = [
            ("Personalise your desktop", "Configure displays, appearance, keyboard and more.", ["systemsettings"]),
            ("Browse your files", "Open the file manager.", ["dolphin"]),
            ("Open the terminal", "Use the command line and developer tools.", ["konsole"]),
            ("System information", "Inspect hardware and operating-system details.", ["kinfocenter"]),
        ]
        for heading, detail, command in actions:
            card = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=12); card.add_css_class("card")
            text = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=4); text.set_hexpand(True)
            h = Gtk.Label(label=heading); h.set_xalign(0); h.add_css_class("heading")
            p = Gtk.Label(label=detail); p.set_xalign(0); p.set_wrap(True); p.add_css_class("dim-label")
            text.append(h); text.append(p); card.append(text)
            button = Gtk.Button(label="Open"); button.connect("clicked", lambda _b, cmd=command: subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL))
            card.append(button); root.append(card)
        footer = Gtk.Label(label="OQARO OS Developer Preview · Built on Linux")
        footer.set_xalign(0); footer.add_css_class("dim-label"); root.append(footer)
        win.present()

if __name__ == "__main__":
    Welcome().run()
