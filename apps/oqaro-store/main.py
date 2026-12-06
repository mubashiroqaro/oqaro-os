#!/usr/bin/python3
"""OQARO Store: curated desktop app catalogue with explicit install confirmation."""
import subprocess
import gi
gi.require_version('Gtk','4.0')
from gi.repository import Gtk, Gio
CATALOG=[
 ('Firefox','Web browser','firefox-esr','Internet'),('LibreOffice','Office productivity suite','libreoffice','Productivity'),
 ('VLC','Media player','vlc','Media'),('GIMP','Image editor','gimp','Creative'),('Kdenlive','Video editor','kdenlive','Creative'),
 ('Thunderbird','Email and calendar','thunderbird','Productivity'),('KeePassXC','Password manager','keepassxc','Security'),
 ('OBS Studio','Recording and streaming','obs-studio','Creative'),('Blender','3D creation suite','blender','Creative'),
 ('Audacity','Audio editor','audacity','Media')]
class Store(Gtk.Application):
 def __init__(self): super().__init__(application_id='com.oqaro.Store',flags=Gio.ApplicationFlags.DEFAULT_FLAGS)
 def do_activate(self):
  win=Gtk.ApplicationWindow(application=self,title='OQARO Store',default_width=760,default_height=680)
  root=Gtk.Box(orientation=Gtk.Orientation.VERTICAL,spacing=14); root.set_margin_top(22); root.set_margin_bottom(22); root.set_margin_start(24); root.set_margin_end(24); win.set_child(root)
  title=Gtk.Label(label='OQARO Store',xalign=0); title.add_css_class('title-1'); root.append(title)
  desc=Gtk.Label(label='Discover trusted applications for your OQARO workstation.',xalign=0); desc.add_css_class('dim-label'); root.append(desc)
  search=Gtk.SearchEntry(placeholder_text='Search applications…'); root.append(search)
  status=Gtk.Label(label='Choose an application to review its installation command.',xalign=0); status.set_wrap(True); root.append(status)
  listing=Gtk.ListBox(); listing.set_selection_mode(Gtk.SelectionMode.NONE); scroll=Gtk.ScrolledWindow(); scroll.set_vexpand(True); scroll.set_child(listing); root.append(scroll)
  rows=[]
  for name,detail,pkg,category in CATALOG:
   row=Gtk.Box(spacing=12); row.set_margin_top(9); row.set_margin_bottom(9); row.set_margin_start(10); row.set_margin_end(10)
   labels=Gtk.Box(orientation=Gtk.Orientation.VERTICAL,spacing=3); labels.set_hexpand(True)
   n=Gtk.Label(label=name,xalign=0); n.add_css_class('heading'); d=Gtk.Label(label=f'{detail} · {category}',xalign=0); d.add_css_class('dim-label'); labels.append(n); labels.append(d); row.append(labels)
   button=Gtk.Button(label='Install'); row.append(button)
   def install(_b, package=pkg, app=name):
    dialog=Gtk.AlertDialog(message=f'Install {app}?',detail=f'This will ask the system package manager to install {package}. Administrator authentication may be required.',buttons=['Cancel','Install']); dialog.set_cancel_button(0); dialog.set_default_button(0)
    dialog.choose.begin(win,None,lambda dlg,res: self.confirm_install(dlg,res,package,app,status))
   button.connect('clicked',install); listing.append(row); rows.append((name,row))
  def filter_rows(entry):
   query=entry.get_text().casefold()
   for name,row in rows: row.set_visible(query in name.casefold() or any(query in x.casefold() for x in CATALOG if x[0]==name for x in x[1:]))
  search.connect('search-changed',filter_rows); win.present()
 def confirm_install(self,dialog,result,pkg,name,status):
  try: choice=dialog.choose.finish(result)
  except Exception: return
  if choice != 1: return
  try:
   subprocess.Popen(['pkexec','apt-get','install','-y',pkg],start_new_session=True)
   status.set_text(f'Installation requested for {name}. Follow the administrator authentication prompt and package manager output.')
  except OSError as exc: status.set_text(f'Could not start installer: {exc}')
if __name__=='__main__': Store().run()
