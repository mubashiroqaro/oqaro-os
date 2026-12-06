#!/usr/bin/python3
"""OQARO Recovery: inspect snapshot capability and invoke Timeshift safely."""
import shutil, subprocess
import gi
gi.require_version("Gtk", "4.0")
from gi.repository import Gtk

class Recovery(Gtk.Application):
    def __init__(self): super().__init__(application_id="com.oqaro.Recovery")
    def do_activate(self):
        win=Gtk.ApplicationWindow(application=self,title="OQARO Recovery")
        win.set_default_size(620,420)
        box=Gtk.Box(orientation=Gtk.Orientation.VERTICAL,spacing=14); box.set_margin_top(24); box.set_margin_bottom(24); box.set_margin_start(24); box.set_margin_end(24)
        title=Gtk.Label(label="System Recovery",xalign=0); title.add_css_class("title-1"); box.append(title)
        info=Gtk.Label(label="Recovery snapshots protect your system before major changes. OQARO does not create or restore snapshots without your explicit action.",xalign=0,wrap=True); box.append(info)
        status=Gtk.Label(label=self.capability(),xalign=0,wrap=True); status.add_css_class("dim-label"); box.append(status)
        list_btn=Gtk.Button(label="View existing snapshots"); list_btn.connect("clicked",lambda *_: self.run_timeshift(status,["--list"])); box.append(list_btn)
        create=Gtk.Button(label="Create snapshot…"); create.connect("clicked",lambda *_: self.confirm(win,status)); box.append(create)
        note=Gtk.Label(label="Restoring snapshots can replace system files and settings. Use the boot recovery environment or Timeshift's restore workflow; this application does not perform unattended restores.",xalign=0,wrap=True); box.append(note)
        win.set_child(box); win.present()
    def capability(self):
        if shutil.which("timeshift"): return "Timeshift detected. Snapshot operations require administrator authentication."
        if shutil.which("btrfs"):
            return "Btrfs tools detected. No automatic snapshot target is configured; install and configure a snapshot manager first."
        return "No snapshot manager detected. Install Timeshift and configure a destination disk to enable snapshots."
    def run_timeshift(self,label,args):
        if not shutil.which("timeshift"):
            label.set_text("Timeshift is not installed. Install it and configure snapshot storage first."); return
        try:
            p=subprocess.run(["pkexec","timeshift",*args],text=True,capture_output=True,timeout=120)
            label.set_text((p.stdout or p.stderr or "Operation finished.")[-2500:])
        except Exception as e: label.set_text(str(e))
    def confirm(self,parent,label):
        d=Gtk.AlertDialog(message="Create a system snapshot?",detail="This requests administrator authentication through pkexec and Timeshift. Ensure a snapshot destination is configured.",buttons=["Cancel","Create snapshot"])
        d.choose(parent,None,self.on_confirm,label)
    def on_confirm(self,d,res,label):
        try:
            if d.choose_finish(res)==1: self.run_timeshift(label,["--create","--comments","OQARO pre-change snapshot","--tags","O"])
        except Exception as e: label.set_text(str(e))
Recovery().run()
