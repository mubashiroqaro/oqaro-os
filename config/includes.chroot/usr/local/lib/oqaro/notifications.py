#!/usr/bin/python3
"""OQARO Notification Centre and system-wide Do Not Disturb control."""
import json, os
from pathlib import Path
import gi
gi.require_version('Gtk','4.0')
from gi.repository import Gtk, Gio
STATE=Path(os.environ.get('XDG_STATE_HOME',str(Path.home()/'.local/state')))/'oqaro'
STORE=STATE/'notifications.json'; PREFS=STATE/'preferences.json'
def preferences():
    try: return json.loads(PREFS.read_text())
    except (OSError,ValueError): return {}
def save_preferences(data):
    STATE.mkdir(parents=True,exist_ok=True); PREFS.write_text(json.dumps(data,indent=2))
class Notifications(Gtk.Application):
    def __init__(self): super().__init__(application_id='com.oqaro.Notifications',flags=Gio.ApplicationFlags.DEFAULT_FLAGS)
    def do_activate(self):
        win=Gtk.ApplicationWindow(application=self,title='OQARO Notification Centre',default_width=560,default_height=650)
        root=Gtk.Box(orientation=Gtk.Orientation.VERTICAL,spacing=12); root.set_margin_top(20); root.set_margin_bottom(20); root.set_margin_start(20); root.set_margin_end(20); win.set_child(root)
        title=Gtk.Label(label='Notification Centre',xalign=0); title.add_css_class('title-1'); root.append(title)
        row=Gtk.Box(spacing=12); root.append(row); row.append(Gtk.Label(label='Do Not Disturb',xalign=0))
        switch=Gtk.Switch(active=preferences().get('do_not_disturb',False)); switch.set_hexpand(True); switch.set_halign(Gtk.Align.END); row.append(switch)
        switch.connect('notify::active',lambda s,_:save_preferences({'do_not_disturb':s.get_active()}))
        clear=Gtk.Button(label='Clear history'); clear.set_halign(Gtk.Align.START); root.append(clear)
        listbox=Gtk.ListBox(); listbox.set_selection_mode(Gtk.SelectionMode.NONE); scroll=Gtk.ScrolledWindow(); scroll.set_vexpand(True); scroll.set_child(listbox); root.append(scroll)
        def refresh():
            child=listbox.get_first_child()
            while child: nxt=child.get_next_sibling(); listbox.remove(child); child=nxt
            try: items=json.loads(STORE.read_text())
            except (OSError,ValueError): items=[]
            if not items: listbox.append(Gtk.Label(label='You are all caught up.',margin_top=40,margin_bottom=40))
            for item in reversed(items[-100:]):
                card=Gtk.Box(orientation=Gtk.Orientation.VERTICAL,spacing=4); card.set_margin_top(10); card.set_margin_bottom(10); card.set_margin_start(12); card.set_margin_end(12); card.add_css_class('card')
                h=Gtk.Label(label=item.get('title','Notification'),xalign=0); h.add_css_class('heading'); card.append(h)
                body=Gtk.Label(label=item.get('body',''),xalign=0,wrap=True); card.append(body); listbox.append(card)
        def clear_history(_):
            STATE.mkdir(parents=True,exist_ok=True); STORE.write_text('[]'); refresh()
        clear.connect('clicked',clear_history); refresh(); win.present()
if __name__=='__main__': Notifications().run()
