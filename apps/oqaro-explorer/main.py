#!/usr/bin/python3
"""OQARO Explorer: GTK4 file manager for the OQARO desktop."""
import os
import subprocess
from pathlib import Path
import gi

gi.require_version('Gtk', '4.0')
from gi.repository import Gtk, Gio, GLib

CSS = b'''
window { background: #09152b; color: #edf4ff; }
.header { background: #101f3d; padding: 10px; border-bottom: 1px solid #2d4b79; }
.sidebar { background: #0d1b35; padding: 12px; }
.pathbar { background: #142747; border: 1px solid #34517d; border-radius: 9px; padding: 5px; }
.file-row { padding: 8px; border-radius: 8px; }
.file-row:hover { background: #1a3762; }
.muted { color: #9fb5d6; }
'''

class Explorer(Gtk.Application):
    def __init__(self):
        super().__init__(application_id='com.oqaro.Explorer', flags=Gio.ApplicationFlags.DEFAULT_FLAGS)
        self.current = Path.home()
        self.show_hidden = False

    def do_activate(self):
        provider = Gtk.CssProvider(); provider.load_from_data(CSS)
        Gtk.StyleContext.add_provider_for_display(self.get_active_window().get_display() if self.get_active_window() else __import__('gi').repository.Gdk.Display.get_default(), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)
        self.win = Gtk.ApplicationWindow(application=self, title='OQARO Explorer', default_width=1080, default_height=700)
        root = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        self.win.set_child(root)
        header = Gtk.Box(spacing=8); header.add_css_class('header')
        for label, fn in [('←', self.back), ('→', self.forward), ('↑', self.up), ('＋ Folder', self.new_folder), ('View hidden', self.toggle_hidden)]:
            b=Gtk.Button(label=label); b.connect('clicked', lambda _b, f=fn: f()); header.append(b)
        self.search = Gtk.SearchEntry(placeholder_text='Search this folder'); self.search.set_hexpand(True)
        self.search.connect('search-changed', lambda _e: self.refresh())
        header.append(self.search); root.append(header)
        split=Gtk.Paned(orientation=Gtk.Orientation.HORIZONTAL); split.set_position(225); split.set_vexpand(True); root.append(split)
        side=Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=5); side.add_css_class('sidebar')
        for label, path in [('Home', Path.home()), ('Desktop', Path.home()/'Desktop'), ('Documents', Path.home()/'Documents'), ('Downloads', Path.home()/'Downloads'), ('Pictures', Path.home()/'Pictures'), ('Music', Path.home()/'Music'), ('Videos', Path.home()/'Videos'), ('File System', Path('/'))]:
            b=Gtk.Button(label=label); b.set_halign(Gtk.Align.FILL); b.connect('clicked', lambda _b,p=path: self.navigate(p)); side.append(b)
        split.set_start_child(side)
        pane=Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8); pane.set_margin_top(12); pane.set_margin_start(14); pane.set_margin_end(14)
        self.location=Gtk.Label(xalign=0); self.location.add_css_class('muted'); pane.append(self.location)
        self.listbox=Gtk.ListBox(); self.listbox.set_selection_mode(Gtk.SelectionMode.SINGLE)
        sc=Gtk.ScrolledWindow(); sc.set_child(self.listbox); sc.set_vexpand(True); pane.append(sc)
        split.set_end_child(pane)
        self.status=Gtk.Label(xalign=0); self.status.add_css_class('muted'); self.status.set_margin_start(14); self.status.set_margin_bottom(8); root.append(self.status)
        self.history=[self.current]; self.history_index=0
        self.refresh(); self.win.present()

    def navigate(self, path):
        p=Path(path).expanduser()
        if p.is_dir():
            self.history=self.history[:self.history_index+1]; self.history.append(p); self.history_index+=1; self.current=p; self.refresh()
    def back(self):
        if self.history_index>0: self.history_index-=1; self.current=self.history[self.history_index]; self.refresh()
    def forward(self):
        if self.history_index+1<len(self.history): self.history_index+=1; self.current=self.history[self.history_index]; self.refresh()
    def up(self): self.navigate(self.current.parent)
    def toggle_hidden(self): self.show_hidden=not self.show_hidden; self.refresh()
    def refresh(self):
        if not hasattr(self,'listbox'): return
        child=self.listbox.get_first_child()
        while child:
            nxt=child.get_next_sibling(); self.listbox.remove(child); child=nxt
        self.location.set_text(str(self.current))
        try: entries=sorted(self.current.iterdir(), key=lambda p:(not p.is_dir(),p.name.casefold()))
        except OSError as e: self.status.set_text(f'Cannot open folder: {e}'); return
        q=self.search.get_text().casefold() if hasattr(self,'search') else ''
        shown=0
        for p in entries:
            if (p.name.startswith('.') and not self.show_hidden) or (q and q not in p.name.casefold()): continue
            row=Gtk.ListBoxRow(); box=Gtk.Box(spacing=12); box.add_css_class('file-row')
            icon=Gtk.Image.new_from_icon_name('folder' if p.is_dir() else 'text-x-generic'); icon.set_pixel_size(22); box.append(icon)
            name=Gtk.Label(label=p.name,xalign=0); name.set_hexpand(True); box.append(name)
            meta='Folder' if p.is_dir() else self.size_label(p)
            info=Gtk.Label(label=meta); info.add_css_class('muted'); box.append(info)
            row.set_child(box); row.set_activatable(True); row.connect('activate',lambda _r,path=p:self.open_path(path)); self.listbox.append(row); shown+=1
        self.status.set_text(f'{shown} items  ·  {self.current.stat().st_dev and "OQARO Explorer"}')
    @staticmethod
    def size_label(p):
        try:
            n=p.stat().st_size
            for unit in ('B','KB','MB','GB'):
                if n<1024: return f'{n:.0f} {unit}'
                n/=1024
            return f'{n:.1f} TB'
        except OSError: return '—'
    def open_path(self,p):
        if p.is_dir(): self.navigate(p)
        else: subprocess.Popen(['xdg-open',str(p)],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    def new_folder(self):
        dialog=Gtk.Dialog(title='Create folder',transient_for=self.win,modal=True); dialog.add_button('Cancel',Gtk.ResponseType.CANCEL); dialog.add_button('Create',Gtk.ResponseType.OK)
        entry=Gtk.Entry(placeholder_text='New folder name'); entry.set_margin_top(12); entry.set_margin_bottom(12); entry.set_margin_start(12); entry.set_margin_end(12); dialog.get_content_area().append(entry)
        dialog.connect('response',lambda d,r:self.create_folder(entry.get_text()) if r==Gtk.ResponseType.OK else None); dialog.connect('response',lambda d,r:d.destroy()); dialog.present()
    def create_folder(self,name):
        if not name or name in ('.','..') or '/' in name: return
        try: (self.current/name).mkdir(); self.refresh()
        except OSError as e: self.status.set_text(f'Create folder failed: {e}')

if __name__=='__main__': Explorer().run()
