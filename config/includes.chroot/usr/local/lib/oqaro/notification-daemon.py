#!/usr/bin/python3
"""Freedesktop notification service for OQARO, implemented with Gio D-Bus."""
import json, os, time
from pathlib import Path
import gi
gi.require_version('Gio', '2.0')
from gi.repository import Gio, GLib

BUS_NAME = 'org.freedesktop.Notifications'
OBJECT_PATH = '/org/freedesktop/Notifications'
STATE = Path(os.environ.get('XDG_STATE_HOME', str(Path.home()/'.local/state'))) / 'oqaro'
HISTORY = STATE / 'notifications.json'
PREFS = STATE / 'preferences.json'
XML = '''<node><interface name="org.freedesktop.Notifications">
<method name="GetCapabilities"><arg type="as" direction="out"/></method>
<method name="GetServerInformation"><arg type="s" direction="out"/><arg type="s" direction="out"/><arg type="s" direction="out"/><arg type="s" direction="out"/></method>
<method name="Notify"><arg type="s" direction="in"/><arg type="u" direction="in"/><arg type="s" direction="in"/><arg type="s" direction="in"/><arg type="s" direction="in"/><arg type="as" direction="in"/><arg type="a{sv}" direction="in"/><arg type="i" direction="in"/><arg type="u" direction="out"/></method>
<method name="CloseNotification"><arg type="u" direction="in"/></method>
<signal name="NotificationClosed"><arg type="u"/><arg type="u"/></signal>
<signal name="ActionInvoked"><arg type="u"/><arg type="s"/></signal>
</interface></node>'''

class NotificationServer:
    def __init__(self):
        self.items = []
        self.next_id = 1
        self.node = Gio.DBusNodeInfo.new_for_xml(XML)
        self.loop = GLib.MainLoop()
        self.connection = None
    def load(self):
        try: self.items = json.loads(HISTORY.read_text())[-100:]
        except (OSError, ValueError): self.items = []
    def save(self):
        STATE.mkdir(parents=True, exist_ok=True)
        HISTORY.write_text(json.dumps(self.items[-100:], indent=2))
    def focus_enabled(self):
        try: return bool(json.loads(PREFS.read_text()).get('do_not_disturb', False))
        except (OSError, ValueError): return False
    def handle(self, conn, sender, path, iface, method, params, invocation):
        if method == 'GetCapabilities': invocation.return_value(GLib.Variant('(as)', (['body', 'body-markup', 'actions', 'persistence'],)))
        elif method == 'GetServerInformation': invocation.return_value(GLib.Variant('(ssss)', ('OQARO Notification Service', 'OQARO Project', '0.5.0', '1.2')))
        elif method == 'Notify':
            app, replaces, icon, summary, body, actions, hints, expire = params.unpack()
            ident = int(replaces) if replaces and any(x['id'] == replaces for x in self.items) else self.next_id
            self.next_id = max(self.next_id, ident + 1)
            item = {'id': ident, 'app': app, 'icon': icon, 'title': summary, 'body': body, 'timestamp': int(time.time()), 'timeout': int(expire)}
            if not self.focus_enabled():
                self.items = [x for x in self.items if x['id'] != ident]
                self.items.append(item); self.save()
            invocation.return_value(GLib.Variant('(u)', (ident,)))
        elif method == 'CloseNotification':
            ident, = params.unpack(); self.items = [x for x in self.items if x['id'] != ident]; self.save()
            invocation.return_value(GLib.Variant('()', ()))
            self.connection.emit_signal(None, OBJECT_PATH, BUS_NAME, 'NotificationClosed', GLib.Variant('(uu)', (ident, 3)))
        else: invocation.return_dbus_error('org.freedesktop.Notifications.Error', 'Unknown method')
    def run(self):
        self.load()
        self.connection = Gio.bus_get_sync(Gio.BusType.SESSION, None)
        self.connection.register_object(OBJECT_PATH, self.node.interfaces[0], self.handle, None, None)
        Gio.bus_own_name_on_connection(self.connection, BUS_NAME, Gio.BusNameOwnerFlags.REPLACE, None, None)
        self.loop.run()

if __name__ == '__main__': NotificationServer().run()
