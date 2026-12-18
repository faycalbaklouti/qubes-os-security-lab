#!/usr/bin/python3
# Guest-side probe: after DELAY seconds map one ordinary Gtk window titled
# TITLE, keep it for LIFE seconds, log focus-in and key events.
import sys
import time

import gi
gi.require_version('Gtk', '3.0')
from gi.repository import Gtk, GLib

title, delay, life = sys.argv[1], float(sys.argv[2]), float(sys.argv[3])
log = open('/tmp/probe-%s.log' % title, 'a')


def L(*a):
    log.write('%.3f %s\n' % (time.time(), ' '.join(map(str, a))))
    log.flush()


time.sleep(delay)
w = Gtk.Window(title=title)
w.set_default_size(260, 160)
e = Gtk.Entry()
w.add(e)
w.connect('focus-in-event', lambda *a: L('FOCUS_IN') or False)
w.connect('key-press-event', lambda _w, ev: L('KEY', ev.keyval) or False)
w.connect('destroy', Gtk.main_quit)
w.show_all()
L('MAPPED')
GLib.timeout_add(int(life * 1000), Gtk.main_quit)
Gtk.main()
L('EXIT')
