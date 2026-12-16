# scratch check: the record qui-clipboard writes for its dom0 copy and clear, main vs branch
import os, sys, tempfile
from unittest import mock
sys.modules["pyinotify"] = mock.MagicMock()
import qui.clipboard as c
import qubes_config.widgets.gtk_utils as g
from gi.repository import Gtk, Gdk

d = tempfile.mkdtemp()
names = dict(DATA="bin", DATA_IMAGE="bin.image", METADATA="bin.metadata",
             FROM="bin.source", XEVENT="bin.xevent", APPVIEWER_LOCK="lock")
for mod in (c, g):
    for k, v in names.items():
        if hasattr(mod, k):
            setattr(mod, k, os.path.join(d, v))
clipboard = Gtk.Clipboard.get(Gdk.SELECTION_CLIPBOARD)
clipboard.set_text("hello from dom0", -1)
app = mock.Mock()
if hasattr(c.NotificationApp, "write_metadata"):
    app.write_metadata = c.NotificationApp.write_metadata
for step in (c.NotificationApp.copy_dom0_clipboard, c.NotificationApp.clear_clipboard):
    step(app)
    print("==", step.__name__, "notify:", app.send_notify.call_args_list)
    print(open(os.path.join(d, "bin.metadata")).read().replace("\n", " "))
