#!/usr/bin/python3
"""OQARO Control Centre: GTK4 quick controls backed by Linux system tools."""
import shutil
import subprocess
import gi

gi.require_version("Gtk", "4.0")
from gi.repository import Gtk, Gio, GLib


def run(args):
    if not args or not shutil.which(args[0]):
        return None
    try:
        return subprocess.run(args, text=True, capture_output=True, timeout=3, check=False)
    except (OSError, subprocess.TimeoutExpired):
        return None


class ControlCentre(Gtk.Application):
    def __init__(self):
        super().__init__(application_id="com.oqaro.ControlCentre", flags=Gio.ApplicationFlags.DEFAULT_FLAGS)

    def do_activate(self):
        win = Gtk.ApplicationWindow(application=self, title="OQARO Control Centre")
        win.set_default_size(760, 620)
        win.set_resizable(False)
        css = Gtk.CssProvider()
        css.load_from_data(b"window { background: #0b1224; color: #edf4ff; } .card { background: #17233d; border: 1px solid #293d62; border-radius: 16px; padding: 16px; } .dim-label { color: #a9bad4; }")
        Gtk.StyleContext.add_provider_for_display(win.get_display(), css, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)
        root = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=18)
        root.set_margin_top(28); root.set_margin_bottom(26)
        root.set_margin_start(30); root.set_margin_end(30)
        win.set_child(root)
        header = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=12)
        title_box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=3)
        title = Gtk.Label(label="Control Centre"); title.add_css_class("title-1"); title.set_xalign(0)
        subtitle = Gtk.Label(label="Your OQARO workspace, at a glance")
        subtitle.add_css_class("dim-label"); subtitle.set_xalign(0)
        title_box.append(title); title_box.append(subtitle); header.append(title_box)
        refresh = Gtk.Button(label="Refresh"); refresh.connect("clicked", lambda _b: self.refresh_status())
        refresh.set_halign(Gtk.Align.END); refresh.set_valign(Gtk.Align.CENTER); refresh.set_hexpand(True)
        header.append(refresh); root.append(header)
        grid = Gtk.Grid(column_spacing=12, row_spacing=12); root.append(grid)
        self.status_labels = {}
        controls = [
            ("Wi-Fi", "wifi", "nmcli radio wifi", "nmcli radio wifi on", "nmcli radio wifi off"),
            ("Bluetooth", "bluetooth", "bluetoothctl show", "bluetoothctl power on", "bluetoothctl power off"),
            ("Firewall", "firewall", "ufw status", "pkexec ufw enable", "pkexec ufw disable"),
        ]
        for index, (label, key, status_cmd, on_cmd, off_cmd) in enumerate(controls):
            card = self.make_card(label, "Live status from your system service")
            state = Gtk.Label(label="Checking…"); state.add_css_class("dim-label"); state.set_xalign(0)
            card.append(state); self.status_labels[key] = (state, status_cmd)
            actions = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
            for caption, command in (("Turn on", on_cmd), ("Turn off", off_cmd)):
                button = Gtk.Button(label=caption); button.connect("clicked", self.perform, command.split())
                actions.append(button)
            card.append(actions); grid.attach(card, index % 2, index // 2, 1, 1)
        sound = self.make_card("Sound", "System output volume")
        volume = Gtk.Scale.new_with_range(Gtk.Orientation.HORIZONTAL, 0, 100, 1)
        volume.set_hexpand(True); volume.set_value(50); volume.set_draw_value(True)
        volume.set_value_pos(Gtk.PositionType.RIGHT); volume.connect("value-changed", self.set_volume)
        sound.append(volume); grid.attach(sound, 1, 1, 1, 1)
        power = self.make_card("Power profile", "Choose a performance profile")
        profiles = Gtk.DropDown.new_from_strings(["Balanced", "Power saver", "Performance"])
        profiles.connect("notify::selected", self.set_power_profile)
        power.append(profiles); grid.attach(power, 0, 2, 1, 1)
        brightness = self.make_card("Display brightness", "Hardware-aware display control")
        self.brightness_note = Gtk.Label(label="Checking brightness controller…")
        self.brightness_note.add_css_class("dim-label"); self.brightness_note.set_xalign(0)
        brightness.append(self.brightness_note); grid.attach(brightness, 1, 2, 1, 1)
        footer = Gtk.Label(label="OQARO OS · Controls are connected to installed Linux services")
        footer.add_css_class("dim-label"); footer.set_xalign(0); root.append(footer)
        self.refresh_status(); GLib.timeout_add_seconds(15, self.refresh_status); win.present()

    def make_card(self, heading, detail):
        card = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10)
        card.add_css_class("card"); card.set_size_request(330, 132)
        card.set_margin_top(8); card.set_margin_bottom(8)
        h = Gtk.Label(label=heading); h.add_css_class("heading"); h.set_xalign(0)
        d = Gtk.Label(label=detail); d.add_css_class("dim-label"); d.set_xalign(0); d.set_wrap(True)
        card.append(h); card.append(d); return card

    def perform(self, _button, command):
        result = run(command)
        if result is None or result.returncode != 0:
            self.notify("Control unavailable", "The service, command or required permission is unavailable.")
        else:
            self.notify("OQARO Control Centre", "System setting updated.")
        self.refresh_status()

    def set_volume(self, scale):
        run(["pactl", "set-sink-volume", "@DEFAULT_SINK@", f"{int(scale.get_value())}%"])

    def set_power_profile(self, dropdown, _param):
        names = ["balanced", "power-saver", "performance"]
        index = dropdown.get_selected()
        if index < len(names): run(["powerprofilesctl", "set", names[index]])

    def refresh_status(self):
        for key, (label, command) in self.status_labels.items():
            result = run(command.split())
            if result is None or result.returncode != 0: text = "Not available"
            elif key == "wifi": text = "On" if result.stdout.strip() == "enabled" else "Off"
            elif key == "bluetooth": text = "On" if "Powered: yes" in result.stdout else "Off"
            else: text = "Enabled" if "Status: active" in result.stdout else "Disabled"
            label.set_text(text)
        self.brightness_note.set_text("Brightness controller detected" if shutil.which("brightnessctl") else "No brightness controller detected")
        return True

    def notify(self, title, message):
        notification = Gio.Notification.new(title); notification.set_body(message)
        self.send_notification("oqaro-control-centre", notification)


if __name__ == "__main__": ControlCentre().run()
