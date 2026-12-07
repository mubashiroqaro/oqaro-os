#!/usr/bin/python3
"""OQARO Shell: branded desktop surface, launcher and application dock."""
import datetime
import shutil
import subprocess
import gi

gi.require_version("Gtk", "4.0")
from gi.repository import Gtk, Gio, GLib, Gdk

APPS = [
    ("Explorer", "folder", ["oqaro-explorer"]),
    ("Browser", "web-browser", ["firefox-esr"]),
    ("OQARO Store", "software-center", ["plasma-discover"]),
    ("OQARO Studio", "applications-development", ["oqaro-studio"]),
    ("Settings", "preferences-system", ["oqaro-settings"]),
    ("Control Centre", "preferences-system-network", ["oqaro-control-centre"]),
    ("Terminal", "utilities-terminal", ["konsole"]),
    ("System Monitor", "utilities-system-monitor", ["plasma-systemmonitor"]),
    ("Notifications", "notifications", ["oqaro-notifications"]),
    ("Software Update", "system-software-update", ["oqaro-update"]),
    ("Recovery", "drive-harddisk", ["oqaro-recovery"]),
    ("Virtual Desktops", "preferences-desktop-display", ["oqaro-desktops"]),
    ("Lock Screen", "system-lock-screen", ["oqaro-lock"]),
    ("System Diagnostics", "utilities-system-monitor", ["oqaro-diagnostics"]),
    ("Workspaces", "preferences-desktop-display", ["oqaro-workspaces"]),
]

CSS = b"""
window.oqaro-shell { background: #050b1a; color: #f3f7ff; }
.topbar { background: rgba(9,16,32,.72); border-bottom: 1px solid rgba(164,196,238,.16); padding: 10px 22px; }
.brand { font-weight: 800; font-size: 15px; letter-spacing: 1.8px; color: #eaf3ff; }
.muted { color: #a9bbd8; }
.hero { background: linear-gradient(135deg, rgba(8,20,48,.66) 0%, rgba(7,17,40,.58) 48%, rgba(4,10,24,.78) 100%), url("/usr/share/backgrounds/oqaro/oqaro-wallpaper.svg"); background-size: cover; background-position: center; }
.hero-title { font-size: 62px; font-weight: 300; letter-spacing: 6px; color: #f5f8ff; }
.edition { color: #83c8ff; font-size: 12px; font-weight: 800; letter-spacing: 3px; }
.orion-mark { color: #78c7ff; font-size: 42px; }
.hero-wordmark { font-size: 68px; font-weight: 750; letter-spacing: 9px; }
.hero-subtitle { color: #c0d0ea; font-size: 17px; letter-spacing: .4px; }
.tile { background: rgba(22,39,68,.70); border: 1px solid rgba(150,190,239,.22); border-radius: 18px; padding: 17px; color: #f3f7ff; transition: background-color 180ms ease, border-color 180ms ease; }
.tile:hover { background: rgba(58,91,143,.94); border-color: #a7d9ff; }
.dock { background: rgba(20,30,49,.78); border: 1px solid rgba(190,211,242,.24); border-radius: 22px; padding: 9px 13px; }
.dock button { min-width: 48px; min-height: 48px; border-radius: 13px; font-size: 22px; }
.dock button:hover { background: rgba(105,155,220,.42); }
.taskbar { background: transparent; padding: 0 0 18px; }
.start-button { background: rgba(43,91,158,.62); border: 1px solid rgba(170,210,255,.34); border-radius: 14px; padding: 0 15px; font-weight: 700; }
.search-pill { background: rgba(22,35,58,.82); border: 1px solid rgba(190,211,242,.22); border-radius: 18px; padding: 5px 12px; color: #dce9fb; }
.welcome { opacity: 1; }
.launcher { box-shadow: 0 22px 70px rgba(0,0,0,.48); }
button.flat { color: #edf4ff; }
.launcher { background: rgba(12,25,52,.98); border: 1px solid #3a5c91; border-radius: 20px; padding: 18px; }
"""


def launch(command):
    if not shutil.which(command[0]):
        return False
    try:
        subprocess.Popen(command, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        return True
    except OSError:
        return False


class OqaroShell(Gtk.Application):
    def __init__(self):
        super().__init__(application_id="com.oqaro.Shell", flags=Gio.ApplicationFlags.DEFAULT_FLAGS)

    def do_activate(self):
        display = Gdk.Display.get_default()
        provider = Gtk.CssProvider()
        provider.load_from_data(CSS)
        Gtk.StyleContext.add_provider_for_display(display, provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)
        self.win = Gtk.ApplicationWindow(application=self)
        self.win.set_title("OQARO OS — Orion Edition")
        self.win.add_css_class("oqaro-shell")
        self.win.fullscreen()
        self.win.set_decorated(False)

        outer = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)
        self.win.set_child(outer)
        outer.append(self.topbar())
        body = Gtk.Overlay()
        body.add_css_class("hero")
        outer.append(body)
        intro = Gtk.Revealer()
        intro.set_transition_type(Gtk.RevealerTransitionType.SLIDE_UP)
        intro.set_transition_duration(850)
        body.set_child(intro)
        content = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=20)
        content.add_css_class("welcome")
        intro.set_child(content)
        content.set_valign(Gtk.Align.CENTER)
        content.set_halign(Gtk.Align.CENTER)
        content.set_hexpand(True)
        content.set_vexpand(True)
        body.set_child(content)

        edition = Gtk.Label(label="ORION EDITION  •  DEVELOPER PREVIEW")
        edition.add_css_class("edition")
        edition.set_halign(Gtk.Align.CENTER)
        content.append(edition)

        logo = Gtk.Label(label=".oq")
        logo.add_css_class("hero-title")
        logo.set_halign(Gtk.Align.CENTER)
        content.append(logo)
        heading = Gtk.Label(label="OQARO OS")
        heading.add_css_class("hero-title")
        content.append(heading)
        tagline = Gtk.Label(label="Beyond the Boundaries of Computing")
        tagline.add_css_class("hero-subtitle")
        content.append(tagline)

        shortcuts = Gtk.FlowBox()
        shortcuts.set_selection_mode(Gtk.SelectionMode.NONE)
        shortcuts.set_max_children_per_line(4)
        shortcuts.set_min_children_per_line(2)
        shortcuts.set_row_spacing(12)
        shortcuts.set_column_spacing(12)
        shortcuts.set_halign(Gtk.Align.CENTER)
        for name, icon, command in APPS[:4]:
            shortcuts.append(self.app_tile(name, icon, command))
        content.append(shortcuts)

        dock_wrap = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL)
        dock_wrap.add_css_class("taskbar")
        dock_wrap.set_halign(Gtk.Align.CENTER)
        dock_wrap.set_margin_top(8)
        dock_wrap.append(self.dock())
        outer.append(dock_wrap)

        self.launcher_revealer = Gtk.Revealer()
        self.launcher_revealer.set_transition_type(Gtk.RevealerTransitionType.CROSSFADE)
        self.launcher_revealer.set_halign(Gtk.Align.CENTER)
        self.launcher_revealer.set_valign(Gtk.Align.CENTER)
        self.launcher_revealer.set_child(self.launcher_panel())
        body.add_overlay(self.launcher_revealer)
        self.win.present()
        GLib.timeout_add(180, lambda: intro.set_reveal_child(True) or GLib.SOURCE_REMOVE)
        GLib.timeout_add_seconds(1, self.update_clock)

    def topbar(self):
        bar = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=16)
        bar.add_css_class("topbar")
        brand = Gtk.Label(label="✦  OQARO  /  ORION")
        brand.add_css_class("brand")
        bar.append(brand)
        for label in ("File", "Edit", "View", "Window", "Help"):
            button = Gtk.Button(label=label)
            button.add_css_class("flat")
            bar.append(button)
        spacer = Gtk.Box(); spacer.set_hexpand(True); bar.append(spacer)
        self.clock = Gtk.Label(label="")
        self.clock.add_css_class("muted")
        bar.append(self.clock)
        quick = Gtk.Button(label="☰  Control Centre")
        quick.add_css_class("flat")
        quick.connect("clicked", lambda _b: launch(["oqaro-control-centre"]))
        bar.append(quick)
        power = Gtk.Button(label="⏻")
        power.add_css_class("flat")
        power.connect("clicked", lambda _b: self.power_menu())
        bar.append(power)
        self.update_clock()
        return bar

    def app_tile(self, name, icon, command):
        button = Gtk.Button()
        button.add_css_class("tile")
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=7)
        image = Gtk.Image.new_from_icon_name(icon)
        image.set_pixel_size(30)
        label = Gtk.Label(label=name)
        box.append(image); box.append(label)
        button.set_child(box)
        button.connect("clicked", lambda _b, cmd=command: launch(cmd))
        return button

    def dock(self):
        dock = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=7)
        dock.add_css_class("dock")
        launcher = Gtk.Button(label="✦  Start")
        launcher.add_css_class("start-button")
        launcher.set_tooltip_text("Open OQARO applications")
        launcher.connect("clicked", lambda _b: self.launcher_revealer.set_reveal_child(not self.launcher_revealer.get_reveal_child()))
        dock.append(launcher)
        search = Gtk.Button(label="⌕  Search")
        search.add_css_class("search-pill")
        search.connect("clicked", lambda _b: self.launcher_revealer.set_reveal_child(True))
        dock.append(search)
        for name, icon, command in APPS[:8]:
            button = Gtk.Button()
            button.add_css_class("flat")
            button.set_child(Gtk.Image.new_from_icon_name(icon))
            button.set_tooltip_text(name)
            button.connect("clicked", lambda _b, cmd=command: launch(cmd))
            dock.append(button)
        return dock

    def launcher_panel(self):
        panel = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=14)
        panel.add_css_class("launcher")
        panel.set_size_request(520, 430)
        title = Gtk.Label(label="Applications")
        title.add_css_class("title-1")
        title.set_xalign(0)
        panel.append(title)
        search = Gtk.SearchEntry()
        search.set_placeholder_text("Search applications")
        panel.append(search)
        grid = Gtk.FlowBox()
        grid.set_selection_mode(Gtk.SelectionMode.NONE)
        grid.set_max_children_per_line(3)
        grid.set_row_spacing(10); grid.set_column_spacing(10)
        for name, icon, command in APPS:
            grid.append(self.app_tile(name, icon, command))
        def matches(child):
            button = child.get_child()
            tile = button.get_child() if button else None
            label = tile.get_last_child() if tile else None
            query = search.get_text().strip().casefold()
            return not query or (label and query in label.get_text().casefold())
        grid.set_filter_func(matches)
        search.connect("search-changed", lambda _entry: grid.invalidate_filter())
        panel.append(grid)
        close = Gtk.Button(label="Close")
        close.connect("clicked", lambda _b: self.launcher_revealer.set_reveal_child(False))
        close.set_halign(Gtk.Align.END)
        panel.append(close)
        return panel

    def power_menu(self):
        dialog = Gtk.MessageDialog(transient_for=self.win, modal=True, message_type=Gtk.MessageType.QUESTION,
                                   buttons=Gtk.ButtonsType.CANCEL, text="Power options")
        dialog.set_secondary_text("Choose a system action from the desktop session.")
        dialog.add_button("Lock", 1); dialog.add_button("Log out", 2); dialog.add_button("Shut down", 3); dialog.add_button("Restart", 4)
        dialog.connect("response", self.power_response)
        dialog.present()

    def power_response(self, dialog, response):
        dialog.destroy()
        commands = {1: ["loginctl", "lock-session"], 2: ["qdbus", "org.kde.Shutdown", "/Shutdown", "logout"],
                    3: ["systemctl", "poweroff"], 4: ["systemctl", "reboot"]}
        command = commands.get(response)
        if command:
            if response in (3, 4):
                subprocess.Popen(["pkexec", *command])
            else:
                launch(command)

    def update_clock(self):
        if hasattr(self, "clock"):
            self.clock.set_text(datetime.datetime.now().strftime("%a %d %b  %H:%M"))
        return True


if __name__ == "__main__":
    OqaroShell().run()
