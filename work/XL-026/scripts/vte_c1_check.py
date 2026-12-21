import glob
import os
import sys

if "DISPLAY" not in os.environ:
    os.environ["DISPLAY"] = ":0"

if not os.environ.get("XAUTHORITY"):
    candidates = (
        glob.glob("/var/run/lightdm/*/:0")
        + glob.glob("/run/lightdm/*/:0")
        + glob.glob("/home/*/.Xauthority")
        + glob.glob("/root/.Xauthority")
    )
    for cand in candidates:
        if os.path.isfile(cand):
            os.environ["XAUTHORITY"] = cand
            break

import gi
gi.require_version("Gtk", "3.0")
gi.require_version("Vte", "2.91")
from gi.repository import GLib, Gtk, Vte

ok, _ = Gtk.init_check([])
print(f"gtk_init_check={ok} DISPLAY={os.environ.get('DISPLAY')} has_xauth={bool(os.environ.get('XAUTHORITY'))}")
if not ok:
    sys.exit(1)

win = Gtk.OffscreenWindow()
win.set_default_size(800, 300)
term = Vte.Terminal()
term.set_size(80, 10)
win.add(term)
win.show_all()

sample = (
    b"LINE1_ESC: \x1b[31mTEXT1\x1b[0m\r\n"
    b"LINE2_DOT: .[31mTEXT1.[0m\r\n"
    b"LINE3_C1:  \xc2\x9b31mTEXT2\xc2\x9b0m\r\n"
)
term.feed(list(sample))

loop = GLib.MainLoop()
GLib.timeout_add(150, loop.quit)
loop.run()

print(f"cols={term.get_column_count()} rows={term.get_row_count()}")
txt = term.get_text_format(Vte.Format.TEXT)
print("VTE_RENDERED_TEXT_START")
print(txt)
print("VTE_RENDERED_TEXT_END")

html = term.get_text_format(Vte.Format.HTML)
print("VTE_RENDERED_HTML_START")
print(html)
print("VTE_RENDERED_HTML_END")
win.destroy()
