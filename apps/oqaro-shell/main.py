#!/usr/bin/python3
"""OQARO Orion Desktop: animated desktop layer, launcher, dock and system panel."""
import datetime
import os
import shutil
import subprocess
from pathlib import Path
import gi

gi.require_version("Gtk", "4.0")
from gi.repository import Gtk, Gio, GLib, Gdk

APPS = [
    ("Explorer", "folder", ["oqaro-explorer"], "Files"),
    ("Browser", "web-browser", ["firefox-esr"], "Internet"),
    ("Store", "software-center", ["plasma-discover"], "System"),
    ("OQARO Studio", "applications-development", ["oqaro-studio"], "Development"),
    ("Settings", "preferences-system", ["oqaro-settings"], "Settings"),
    ("Control Centre", "preferences-system-network", ["oqaro-control-centre"], "Settings"),
    ("Terminal", "utilities-terminal", ["konsole"], "System"),
    ("System Monitor", "utilities-system-monitor", ["plasma-systemmonitor"], "System"),
    ("Notifications", "notifications", ["oqaro-notifications"], "System"),
    ("Software Update", "system-software-update", ["oqaro-update"], "System"),
    ("Recovery", "drive-harddisk", ["oqaro-recovery"], "System"),
    ("Virtual Desktops", "preferences-desktop-display", ["oqaro-desktops"], "System"),
    ("Lock Screen", "system-lock-screen", ["oqaro-lock"], "System"),
    ("System Diagnostics", "utilities-system-monitor", ["oqaro-diagnostics"], "System"),
    ("Workspaces", "preferences-desktop-display", ["oqaro-workspaces"], "System"),
]
CSS = b"""
window.oqaro-desktop { background: #070b1b; color: #f4f7ff; }
.desktop-canvas { background: #070b1b; }
.panel { background: rgba(9,16,34,.82); border: 1px solid rgba(164,190,235,.22); border-radius: 17px; padding: 10px 15px; }
.top-panel { background: rgba(8,14,30,.72); border: 1px solid rgba(164,190,235,.15); border-radius: 0 0 16px 16px; padding: 8px 18px; }
.brand { color: #f4f7ff; font-size: 14px; font-weight: 850; letter-spacing: 2px; }
.dim { color: #a9bad7; }
.desktop-icon { background: rgba(10,22,48,.38); border: 1px solid rgba(160,190,240,.12); border-radius: 16px; padding: 10px 7px; min-width: 88px; min-height: 82px; transition: 180ms ease; }
.desktop-icon:hover { background: rgba(62,95,160,.72); border-color: rgba(165,205,255,.72); box-shadow: 0 8px 28px rgba(0,0,0,.22); }
.desktop-icon label { color: #eef4ff; font-size: 11px; }
.glass { background: rgba(10,19,42,.82); border: 1px solid rgba(155,190,245,.24); border-radius: 24px; padding: 18px; box-shadow: 0 18px 55px rgba(0,0,0,.24); }
.launcher { background: rgba(10,18,39,.97); border: 1px solid rgba(129,171,238,.36); border-radius: 22px; padding: 18px; }
.launcher button, .glass button, .panel button { color: #eef4ff; }
.app-tile { background: rgba(31,49,82,.62); border: 1px solid rgba(151,183,230,.16); border-radius: 16px; padding: 12px; min-width: 112px; min-height: 78px; transition: 180ms ease; }
.app-tile:hover { background: rgba(63,100,163,.82); border-color: #9dcaff; }
.dock { background: rgba(9,17,37,.78); border: 1px solid rgba(170,198,244,.26); border-radius: 24px; padding: 8px 13px; box-shadow: 0 14px 42px rgba(0,0,0,.30); }
.dock button { min-width: 42px; min-height: 42px; border-radius: 12px; }
.dock button:hover { background: rgba(93,143,218,.35); }
.accent { color: #83c7ff; }
.metric { background: rgba(35,54,91,.48); border-radius: 10px; padding: 8px; }
button.flat { color: #eff5ff; }
.search { background: rgba(27,41,69,.88); border: 1px solid rgba(160,190,235,.24); border-radius: 12px; }

"""

def run(command):
    if not command or not shutil.which(command[0]):
        return False
    try:
        subprocess.Popen(command, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        return True
    except OSError:
        return False

class OrionDesktop(Gtk.Application):
    def __init__(self):
        super().__init__(application_id="com.oqaro.OrionDesktop", flags=Gio.ApplicationFlags.DEFAULT_FLAGS)
        self.category = "All"
        self.query = ""

    def do_activate(self):
        provider = Gtk.CssProvider()
        provider.load_from_data(CSS)
        Gtk.StyleContext.add_provider_for_display(Gdk.Display.get_default(), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)
        self.win = Gtk.ApplicationWindow(application=self, title="OQARO Orion Desktop")
        self.win.add_css_class("oqaro-desktop")
        self.win.fullscreen()
        self.win.set_decorated(False)
        self.win.set_child(self.desktop())
        self.install_keyboard_shortcuts()
        self.win.present()
        GLib.timeout_add_seconds(1, self.refresh_clock)
        GLib.timeout_add_seconds(4, self.refresh_metrics)

    def install_keyboard_shortcuts(self):
        """Provide predictable shell shortcuts without replacing KDE's global bindings."""
        keys = Gtk.EventControllerKey()
        keys.connect("key-pressed", self.on_key_pressed)
        self.win.add_controller(keys)

    def on_key_pressed(self, _controller, keyval, _keycode, state):
        ctrl = bool(state & Gdk.ModifierType.CONTROL_MASK)
        if ctrl and keyval == Gdk.KEY_space:
            self.toggle_launcher()
            return True
        if ctrl and keyval == Gdk.KEY_t:
            run(["konsole"])
            return True
        if keyval == Gdk.KEY_Escape:
            if self.launcher_revealer.get_reveal_child():
                self.launcher_revealer.set_reveal_child(False)
                return True
            if self.quick_revealer.get_reveal_child():
                self.quick_revealer.set_reveal_child(False)
                return True
        return False

    def desktop(self):
        canvas = Gtk.Overlay()
        canvas.add_css_class("desktop-canvas")
        background = Gtk.Picture.new_for_filename("/usr/share/backgrounds/oqaro/oqaro-wallpaper.svg")
        background.set_content_fit(Gtk.ContentFit.COVER)
        canvas.set_child(background)
        layout = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)
        canvas.add_overlay(layout)
        layout.append(self.top_panel())
        body = Gtk.Overlay()
        body.set_vexpand(True)
        layout.append(body)
        left = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10)
        left.set_halign(Gtk.Align.START); left.set_valign(Gtk.Align.START)
        left.set_margin_start(22); left.set_margin_top(22)
        left.append(self.desktop_shortcut("Home", "user-home", ["oqaro-explorer", str(Path.home())]))
        left.append(self.desktop_shortcut("Trash", "user-trash", ["xdg-open", "trash:///"]))
        left.append(self.desktop_shortcut("Documents", "folder-documents", ["oqaro-explorer", str(Path.home() / "Documents")]))
        body.add_overlay(left)
        right = self.system_widgets()
        right.set_halign(Gtk.Align.END); right.set_valign(Gtk.Align.CENTER)
        right.set_margin_end(22)
        body.add_overlay(right)
        center = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        center.set_halign(Gtk.Align.CENTER); center.set_valign(Gtk.Align.CENTER)
        mark = Gtk.Label(label="✦  OQARO")
        mark.add_css_class("brand")
        edition = Gtk.Label(label="ORION DESKTOP")
        edition.add_css_class("accent")
        edition.set_margin_top(4)
        center.append(mark); center.append(edition)
        tagline = Gtk.Label(label="Beyond the Boundaries of Computing")
        tagline.add_css_class("dim"); center.append(tagline)
        body.add_overlay(center)
        bottom = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL)
        bottom.set_halign(Gtk.Align.CENTER); bottom.set_valign(Gtk.Align.END)
        bottom.set_margin_bottom(14)
        bottom.append(self.dock())
        body.add_overlay(bottom)
        self.launcher_revealer = Gtk.Revealer()
        self.launcher_revealer.set_transition_type(Gtk.RevealerTransitionType.CROSSFADE)
        self.launcher_revealer.set_transition_duration(240)
        self.launcher_revealer.set_halign(Gtk.Align.START)
        self.launcher_revealer.set_valign(Gtk.Align.END)
        self.launcher_revealer.set_margin_start(18); self.launcher_revealer.set_margin_bottom(82)
        self.launcher_revealer.set_child(self.launcher_panel())
        body.add_overlay(self.launcher_revealer)
        self.quick_revealer = Gtk.Revealer()
        self.quick_revealer.set_transition_type(Gtk.RevealerTransitionType.SLIDE_LEFT)
        self.quick_revealer.set_transition_duration(220)
        self.quick_revealer.set_halign(Gtk.Align.END); self.quick_revealer.set_valign(Gtk.Align.END)
        self.quick_revealer.set_margin_end(18); self.quick_revealer.set_margin_bottom(82)
        self.quick_revealer.set_child(self.quick_panel())
        body.add_overlay(self.quick_revealer)
        return canvas

    def top_panel(self):
        bar = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=14)
        bar.add_css_class("top-panel")
        logo = Gtk.Label(label="✦  OQARO")
        logo.add_css_class("brand"); bar.append(logo)
        edition = Gtk.Label(label="ORION")
        edition.add_css_class("accent"); bar.append(edition)
        spacer = Gtk.Box(); spacer.set_hexpand(True); bar.append(spacer)
        self.clock = Gtk.Label(label="")
        self.clock.add_css_class("dim"); bar.append(self.clock)
        quick = Gtk.Button(label="☷  Quick Settings")
        quick.add_css_class("flat")
        quick.connect("clicked", lambda _b: self.toggle_quick())
        bar.append(quick)
        bell = Gtk.Button(label="♧")
        bell.set_tooltip_text("Notifications")
        bell.connect("clicked", lambda _b: run(["oqaro-notifications"]))
        bar.append(bell)
        power = Gtk.Button(label="⏻")
        power.set_tooltip_text("Power options")
        power.connect("clicked", lambda _b: self.power_menu())
        bar.append(power)
        self.refresh_clock()
        return bar

    def desktop_shortcut(self, name, icon, command):
        button = Gtk.Button()
        button.add_css_class("desktop-icon")
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=5)
        box.set_halign(Gtk.Align.CENTER)
        image = Gtk.Image.new_from_icon_name(icon); image.set_pixel_size(34)
        label = Gtk.Label(label=name)
        box.append(image); box.append(label)
        button.set_child(box)
        button.connect("clicked", lambda _b, cmd=command: run(cmd))
        return button

    def system_widgets(self):
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10)
        box.add_css_class("glass")
        clock = Gtk.Label(label="ORION STATUS")
        clock.add_css_class("accent"); box.append(clock)
        self.metric_labels = {}
        for key, title in (("cpu", "Processor"), ("memory", "Memory"), ("disk", "Storage")):
            card = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=3)
            card.add_css_class("metric")
            heading = Gtk.Label(label=title); heading.set_xalign(0)
            value = Gtk.Label(label="Reading…"); value.add_css_class("dim"); value.set_xalign(0)
            card.append(heading); card.append(value); box.append(card)
            self.metric_labels[key] = value
        self.refresh_metrics()
        return box

    def dock(self):
        dock = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=5)
        dock.add_css_class("dock")
        start = Gtk.Button(label="✦")
        start.set_tooltip_text("OQARO Applications")
        start.connect("clicked", lambda _b: self.toggle_launcher())
        dock.append(start)
        for name, icon, command, category in APPS[:9]:
            button = Gtk.Button()
            button.add_css_class("flat")
            image = Gtk.Image.new_from_icon_name(icon); image.set_pixel_size(23)
            button.set_child(image); button.set_tooltip_text(name)
            button.connect("clicked", lambda _b, cmd=command: run(cmd))
            dock.append(button)
        divider = Gtk.Separator(orientation=Gtk.Orientation.VERTICAL); dock.append(divider)
        quick = Gtk.Button(label="☷")
        quick.set_tooltip_text("Quick Settings")
        quick.connect("clicked", lambda _b: self.toggle_quick())
        dock.append(quick)
        return dock

    def launcher_panel(self):
        panel = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10)
        panel.add_css_class("launcher")
        panel.set_size_request(440, 570)
        header = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        title = Gtk.Label(label="Applications"); title.add_css_class("title-1"); title.set_xalign(0); title.set_hexpand(True)
        header.append(title)
        close = Gtk.Button(label="×"); close.connect("clicked", lambda _b: self.toggle_launcher()); header.append(close)
        panel.append(header)
        search = Gtk.SearchEntry(); search.set_placeholder_text("Search apps and tools…")
        search.connect("search-changed", lambda entry: self.set_query(entry.get_text()))
        panel.append(search)
        categories = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=5)
        for category in ("All", "Files", "Internet", "Development", "Settings", "System"):
            button = Gtk.Button(label=category)
            button.connect("clicked", lambda _b, value=category: self.set_category(value))
            categories.append(button)
        panel.append(categories)
        self.app_grid = Gtk.FlowBox()
        self.app_grid.set_selection_mode(Gtk.SelectionMode.NONE)
        self.app_grid.set_max_children_per_line(3)
        self.app_grid.set_min_children_per_line(2)
        self.app_grid.set_row_spacing(8); self.app_grid.set_column_spacing(8)
        self.app_grid.set_filter_func(self.filter_app)
        for name, icon, command, category in APPS:
            self.app_grid.append(self.app_tile(name, icon, command, category))
        scroll = Gtk.ScrolledWindow(); scroll.set_vexpand(True); scroll.set_child(self.app_grid)
        panel.append(scroll)
        footer = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        for label, command in (("Settings", ["oqaro-settings"]), ("Power", ["systemctl", "poweroff"])):
            button = Gtk.Button(label=label)
            button.connect("clicked", lambda _b, cmd=command: run(cmd))
            footer.append(button)
        panel.append(footer)
        return panel

    def app_tile(self, name, icon, command, category):
        button = Gtk.Button(); button.add_css_class("app-tile")
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=6)
        image = Gtk.Image.new_from_icon_name(icon); image.set_pixel_size(27)
        label = Gtk.Label(label=name); label.set_wrap(True)
        box.append(image); box.append(label); button.set_child(box)
        button.connect("clicked", lambda _b, cmd=command: self.launch_app(cmd))
        button.set_tooltip_text(f"{name} · {category}")
        button._oqaro_name = name
        button._oqaro_category = category
        button._oqaro_command = command
        return button

    def filter_app(self, child):
        button = child.get_child()
        if button is None: return False
        name = getattr(button, "_oqaro_name", "").casefold()
        category = getattr(button, "_oqaro_category", "")
        command = " ".join(getattr(button, "_oqaro_command", [])).casefold()
        searchable = " ".join((name, category.casefold(), command))
        return (self.category == "All" or category == self.category) and (not self.query or self.query in searchable)

    def launch_app(self, command):
        launched = run(command)
        if launched:
            self.launcher_revealer.set_reveal_child(False)
            self.quick_revealer.set_reveal_child(False)
        return launched

    def set_query(self, value):
        self.query = value.strip().casefold()
        self.app_grid.invalidate_filter()

    def set_category(self, value):
        self.category = value
        self.app_grid.invalidate_filter()

    def quick_panel(self):
        panel = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        panel.add_css_class("glass"); panel.set_size_request(340, 360)
        title = Gtk.Label(label="Quick Settings"); title.add_css_class("title-1"); title.set_xalign(0); panel.append(title)
        for title, subtitle, command in (
            ("Control Centre", "Network, sound, power and display", ["oqaro-control-centre"]),
            ("Notifications", "View recent system notifications", ["oqaro-notifications"]),
            ("Display Settings", "Resolution and display layout", ["systemsettings"]),
            ("System Monitor", "Performance and running processes", ["plasma-systemmonitor"]),
            ("Software Updates", "Keep OQARO up to date", ["oqaro-update"]),
            ("Lock Screen", "Secure this session", ["oqaro-lock"]),
            ("Open Files", "Browse your folders", ["oqaro-explorer"]),
        ):
            button = Gtk.Button(label=f"{title}\n{subtitle}")
            button.set_halign(Gtk.Align.FILL)
            button.connect("clicked", lambda _b, cmd=command: run(cmd))
            panel.append(button)
        close = Gtk.Button(label="Close")
        close.connect("clicked", lambda _b: self.toggle_quick())
        panel.append(close)
        return panel

    def toggle_launcher(self):
        self.launcher_revealer.set_reveal_child(not self.launcher_revealer.get_reveal_child())

    def toggle_quick(self):
        self.quick_revealer.set_reveal_child(not self.quick_revealer.get_reveal_child())

    def refresh_clock(self):
        if hasattr(self, "clock"):
            self.clock.set_text(datetime.datetime.now().strftime("%a %d %b   %H:%M"))
        return True

    def refresh_metrics(self):
        if hasattr(self, "metric_labels"):
            try:
                lines = Path("/proc/stat").read_text().splitlines()[0].split()[1:]
                total = sum(map(int, lines)); idle = int(lines[3])
                if hasattr(self, "_cpu_prev"):
                    dt = total - self._cpu_prev[0]; di = idle - self._cpu_prev[1]
                    self.metric_labels["cpu"].set_text(f"{(100 * (dt-di) / dt):.0f}% used" if dt else "—")
                self._cpu_prev = (total, idle)
            except (OSError, ValueError, IndexError):
                self.metric_labels["cpu"].set_text("Unavailable")
            try:
                values = {}
                for line in Path("/proc/meminfo").read_text().splitlines():
                    key, value = line.split(":", 1); values[key] = int(value.strip().split()[0])
                used = values["MemTotal"] - values.get("MemAvailable", values["MemFree"])
                self.metric_labels["memory"].set_text(f"{100*used/values['MemTotal']:.0f}% used")
            except (OSError, ValueError, KeyError):
                self.metric_labels["memory"].set_text("Unavailable")
            try:
                stat = os.statvfs("/")
                used = 100 * (stat.f_blocks-stat.f_bfree) / stat.f_blocks
                self.metric_labels["disk"].set_text(f"{used:.0f}% used")
            except (OSError, ZeroDivisionError):
                self.metric_labels["disk"].set_text("Unavailable")
        return True

    def power_menu(self):
        dialog = Gtk.MessageDialog(transient_for=self.win, modal=True, message_type=Gtk.MessageType.QUESTION,
            buttons=Gtk.ButtonsType.CANCEL, text="Power options")
        dialog.set_secondary_text("Choose an action for this OQARO session.")
        for label, response in (("Lock", 1), ("Log out", 2), ("Restart", 3), ("Shut down", 4)):
            dialog.add_button(label, response)
        dialog.connect("response", self.power_response); dialog.present()

    def power_response(self, dialog, response):
        dialog.destroy()
        commands = {1:["loginctl","lock-session"], 2:["qdbus","org.kde.Shutdown","/Shutdown","logout"],
                    3:["systemctl","reboot"], 4:["systemctl","poweroff"]}
        command = commands.get(response)
        if command: run(command)

if __name__ == "__main__":
    OrionDesktop().run()
