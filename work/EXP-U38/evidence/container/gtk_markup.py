"""Render a device description through Gtk.Label.set_markup(), as qui/devices/actionable_widgets.py
does with device.name. The 'cve' markup is Pango's upstream #902 test attributes written as a span."""
import sys

import gi

gi.require_version('Gtk', '3.0')
gi.require_version('Pango', '1.0')
from gi.repository import GLib, Gtk, Pango

FEATURES = ('kern=1,liga=1,clig=1,dlig=1,hlig=1,smcp=1,pcap=1,c2sc=1,c2pc=1,unic=1,'
            'cpsp=1,case=1,calt=1,swsh=1,hist=1,salt=1,nalt=1,ruby=1,ss01=1,ss02=1,'
            'ss03=1,ss04=1,ss05=1,ss06=1,ss07=1,ss08=1,ss09=1,ss10=1,ss11=1,ss12=1')
DESCRIPTIONS = {
    'benign': '?******: <span foreground="red">Hello</span> unknown',
    'cve-2026-147323': f'?******: <span font_features="{FEATURES}" letter_spacing="1024">Hello</span> unknown',
}

name = sys.argv[1]
print('pango', Pango.version_string(), 'gtk', Gtk.get_major_version(), Gtk.get_minor_version(),
      Gtk.get_micro_version(), flush=True)
window = Gtk.Window()
label = Gtk.Label(xalign=0)
label.set_markup(DESCRIPTIONS[name])
window.add(label)
window.show_all()
GLib.timeout_add(1500, Gtk.main_quit)
Gtk.main()
print('rendered, label width', label.get_allocated_width(), flush=True)
