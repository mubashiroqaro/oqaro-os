#!/usr/bin/python3
"""OQARO Update: transparent Debian update workflow with explicit consent."""
import subprocess
import threading
import gi

gi.require_version('Gtk', '4.0')
from gi.repository import Gtk, Gio, GLib


def command(args, timeout=900):
    try:
        return subprocess.run(args, text=True, capture_output=True, timeout=timeout, check=False)
    except (OSError, subprocess.TimeoutExpired) as exc:
        return None


class UpdateApp(Gtk.Application):
    def __init__(self):
        super().__init__(application_id='com.oqaro.Update', flags=Gio.ApplicationFlags.DEFAULT_FLAGS)

    def do_activate(self):
        win = Gtk.ApplicationWindow(application=self, title='OQARO Update')
        win.set_default_size(680, 480)
        root = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=14)
        root.set_margin_top(28); root.set_margin_bottom(28)
        root.set_margin_start(30); root.set_margin_end(30)
        win.set_child(root)
        title = Gtk.Label(label='Software Update'); title.add_css_class('title-1'); title.set_xalign(0)
        root.append(title)
        desc = Gtk.Label(label='Keep OQARO and its installed applications secure and up to date.')
        desc.set_xalign(0); desc.set_wrap(True); desc.add_css_class('dim-label'); root.append(desc)
        self.status = Gtk.Label(label='Updates have not been checked yet.')
        self.status.set_xalign(0); self.status.set_wrap(True); root.append(self.status)
        self.output = Gtk.TextView(); self.output.set_editable(False); self.output.set_monospace(True)
        self.output.set_wrap_mode(Gtk.WrapMode.WORD_CHAR)
        scroll = Gtk.ScrolledWindow(); scroll.set_vexpand(True); scroll.set_child(self.output); root.append(scroll)
        actions = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=10)
        check = Gtk.Button(label='Check for updates'); check.connect('clicked', lambda _b: self.run_task('check'))
        install = Gtk.Button(label='Install updates'); install.add_css_class('suggested-action')
        install.connect('clicked', self.confirm_install)
        actions.append(check); actions.append(install); root.append(actions)
        note = Gtk.Label(label='Installing updates requires administrator authentication. Save your work before installing; restart if requested.')
        note.set_wrap(True); note.set_xalign(0); note.add_css_class('dim-label'); root.append(note)
        win.present()

    def confirm_install(self, _button):
        dialog = Gtk.AlertDialog()
        dialog.set_message('Install available system updates?')
        dialog.set_detail('This uses Debian APT through pkexec and may update system packages. Administrator authentication is required.')
        dialog.set_buttons(['Cancel', 'Install updates']); dialog.set_cancel_button(0); dialog.set_default_button(0)
        dialog.choose(self.get_active_window(), None, self.on_confirm)

    def on_confirm(self, dialog, result):
        try: choice = dialog.choose_finish(result)
        except Exception: return
        if choice == 1: self.run_task('install')

    def run_task(self, task):
        self.status.set_text('Working…')
        buffer = self.output.get_buffer(); buffer.set_text('')
        def worker():
            args = ['pkexec', '/usr/bin/apt-get', 'update'] if task == 'check' else ['pkexec', '/usr/bin/apt-get', 'upgrade', '-y']
            result = command(args)
            text = 'Could not start the update command.' if result is None else (result.stdout + '\n' + result.stderr).strip()
            success = result is not None and result.returncode == 0
            GLib.idle_add(self.finish, success, text, task)
        threading.Thread(target=worker, daemon=True).start()

    def finish(self, success, text, task):
        self.output.get_buffer().set_text(text or 'No output returned.')
        if success:
            self.status.set_text('Package lists refreshed.' if task == 'check' else 'Update process completed.')
        else:
            self.status.set_text('Update did not complete. Check the output; authentication may have been cancelled.')
        return False


if __name__ == '__main__': UpdateApp().run()
