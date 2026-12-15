#!/usr/bin/python3
"""Log AT-SPI events of the qrexec prompt: focus, OK-button sensitivity, target text.

usage: u50atspi.py OUT.jsonl SECONDS
"""
import json
import sys
import time

import gi

gi.require_version("Atspi", "2.0")
from gi.repository import Atspi, GLib  # pylint: disable=wrong-import-position

OUT = open(sys.argv[1], "a")
EVENTS = [
    "object:state-changed:sensitive",
    "object:state-changed:enabled",
    "object:state-changed:focused",
    "object:state-changed:showing",
    "object:text-changed:insert",
    "object:text-changed:delete",
    "window:activate",
    "window:deactivate",
    "window:create",
    "window:destroy",
]


def text_of(acc):
    try:
        iface = acc.get_text_iface()
        if iface:
            return Atspi.Text.get_text(iface, 0, -1)
    except GLib.Error:
        pass
    return None


def on_event(ev):
    try:
        app = ev.source.get_application().get_name()
    except (GLib.Error, AttributeError):
        app = None
    if not app or "policy" not in app:
        return
    try:
        role = ev.source.get_role_name()
        name = ev.source.get_name()
    except GLib.Error:
        role = name = None
    rec = {"t": round(time.time(), 4), "type": ev.type, "d1": ev.detail1,
           "d2": ev.detail2, "role": role, "name": name, "app": app}
    if ev.type.startswith("object:text-changed") or role == "text":
        rec["text"] = text_of(ev.source)
    OUT.write(json.dumps(rec) + "\n")
    OUT.flush()


LISTENER = Atspi.EventListener.new(on_event)
for e in EVENTS:
    LISTENER.register(e)
LOOP = GLib.MainLoop()
GLib.timeout_add_seconds(int(sys.argv[2]), LOOP.quit)
OUT.write(json.dumps({"t": round(time.time(), 4), "type": "atspi-start"}) + "\n")
OUT.flush()
LOOP.run()
