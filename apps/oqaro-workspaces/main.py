#!/usr/bin/python3
"""OQARO Workspaces: graphical KDE virtual desktop manager."""
import shutil, subprocess
import gi

gi.require_version("Gtk", "4.0")
from gi.repository import Gtk, Gio

SERVICE, PATH, IFACE = "org.kde.KWin", "/KWin", "org.kde.KWin"


def qdbus():
    for name in ("qdbus6", "qdbus"):
        path = shutil.which(name)
        if path:
            return path
    return None


def invoke(method, *args):
    binary = qdbus()
    if not binary:
        raise RuntimeError("KDE D-Bus tools are unavailable. Install qdbus-qt6 and run inside OQARO's Plasma session.")
    result = subprocess.run([binary, SERVICE, PATH, IFACE + "." + method, *map(str, args)],
                            text=True, capture_output=True, timeout=8)
    if result.returncode:
        raise RuntimeError(result.stderr.strip() or result.stdout.strip() or "KWin rejected the request")
    return result.stdout.strip()


class Workspaces(Gtk.Application):
    def __init__(self):
        super().__init__(application_id="com.oqaro.Workspaces", flags=Gio.ApplicationFlags.DEFAULT_FLAGS)

    def do_activate(self):
        self.window = Gtk.ApplicationWindow(application=self, title="OQARO Workspaces")
        self.window.set_default_size(620, 460)
        self.window.add_css_class("oqaro-panel")
        root = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=16)
        root.set_margin_top(24); root.set_margin_bottom(24); root.set_margin_start(24); root.set_margin_end(24)
        heading = Gtk.Label(label="Workspaces", xalign=0); heading.add_css_class("title-1"); root.append(heading)
        subtitle = Gtk.Label(label="Organise work across separate virtual desktops.", xalign=0); subtitle.add_css_class("dim-label"); root.append(subtitle)
        self.status = Gtk.Label(label="Connecting to KDE Window Manager…", xalign=0, wrap=True); root.append(self.status)
        row = Gtk.Box(spacing=8)
        refresh = Gtk.Button(label="Refresh"); refresh.connect("clicked", lambda *_: self.refresh()); row.append(refresh)
        add = Gtk.Button(label="Add workspace"); add.connect("clicked", lambda *_: self.change_count(1)); row.append(add)
        remove = Gtk.Button(label="Remove last"); remove.connect("clicked", lambda *_: self.change_count(-1)); row.append(remove)
        root.append(row)
        self.workspace_list = Gtk.FlowBox()
        self.workspace_list.set_selection_mode(Gtk.SelectionMode.NONE)
        self.workspace_list.set_max_children_per_line(4)
        self.workspace_list.set_row_spacing(10); self.workspace_list.set_column_spacing(10)
        root.append(self.workspace_list)
        hint = Gtk.Label(label="Workspace switching is handled by KDE KWin. Changes apply to the current logged-in session.", xalign=0, wrap=True)
        hint.add_css_class("dim-label"); root.append(hint)
        self.window.set_child(root); self.window.present(); self.refresh()

    def refresh(self):
        while child := self.workspace_list.get_first_child():
            self.workspace_list.remove(child)
        try:
            count = int(invoke("numberOfDesktops"))
            current = int(invoke("currentDesktop"))
            self.status.set_text(f"{count} workspaces · Currently using workspace {current}")
            for number in range(1, count + 1):
                button = Gtk.Button(label=("✓  " if number == current else "") + f"Workspace {number}")
                button.set_size_request(125, 72)
                button.connect("clicked", lambda _b, n=number: self.switch(n))
                self.workspace_list.append(button)
        except Exception as error:
            self.status.set_text(str(error))

    def change_count(self, delta):
        try:
            count = int(invoke("numberOfDesktops"))
            new_count = max(1, min(16, count + delta))
            if new_count != count:
                invoke("setNumberOfDesktops", new_count)
            self.refresh()
        except Exception as error:
            self.status.set_text(str(error))

    def switch(self, number):
        try:
            invoke("setCurrentDesktop", number)
            self.refresh()
        except Exception as error:
            self.status.set_text(str(error))


Workspaces().run()
