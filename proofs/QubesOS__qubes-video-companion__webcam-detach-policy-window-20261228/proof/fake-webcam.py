#!/usr/bin/python3
"""Run the real sender/webcam.py start-up path with gi, the tray icon and QubesDB faked.

usage: fake-webcam.py TREE REMOTE_DOMAIN SECONDS     (env NOTIFY_DELAY: seconds the notification takes)
The file name must contain "webcam.py": qvc.WebcamDetach checks /proc/PID/cmdline.
"""
import json, os, signal, sys, time, types
from unittest import mock

tree, remote, seconds = sys.argv[1], sys.argv[2], float(sys.argv[3])
qdb_log = os.environ["QDB_LOG"]


class QubesDB:
    def read(self, key):
        return b"sys-usb"

    def write(self, key, value):
        with open(qdb_log, "a") as f:
            f.write(json.dumps([os.getpid(), key, value]) + "\n")


class TrayIcon:
    def __init__(self, *_args):
        # what sender/tray_icon.py does: the SIGTERM handler comes with the icon
        signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))


gi_repository = mock.MagicMock()
gi_repository.GLib.Error = OSError
gi_repository.Notify.Notification.new.return_value.show.side_effect = (
    lambda: time.sleep(float(os.environ.get("NOTIFY_DELAY", "0"))))
sys.modules.update({
    "gi": mock.MagicMock(), "gi.repository": gi_repository,
    "tray_icon": types.SimpleNamespace(TrayIcon=TrayIcon),
    "qubesdb": types.SimpleNamespace(QubesDB=QubesDB),
})
sys.path.insert(0, tree + "/sender")
import webcam  # the real module, with the real service.py behind it

w = object.__new__(webcam.Webcam)
w.port_id = "dev-video0"
w.pidfile = None
w.pidfile_fd = None
webcam.Service.start_service(w, "sys-usb", remote)
print("pid %d streaming to %s" % (os.getpid(), remote), flush=True)
time.sleep(seconds)
