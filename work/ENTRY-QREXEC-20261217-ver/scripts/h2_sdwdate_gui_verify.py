#!/usr/bin/env python3
"""Independent verification harness for Row 35 (sdwdate-gui.Connect)."""
import json, sys, types

PKG_DIR = "/srv/qubes-lab/repos/sdwdate-gui/usr/lib/python3/dist-packages"
sys.path.insert(0, PKG_DIR)

for name in ("schema", "strict_config_parser", "sanitize_string",
             "sanitize_string.sanitize_string_lib", "guimessages",
             "guimessages.check_display", "PyQt5", "PyQt5.QtCore",
             "PyQt5.QtGui", "PyQt5.QtWidgets", "PyQt5.QtNetwork"):
    sys.modules[name] = types.ModuleType(name)

class FakeSchema:
    def __init__(self, *a, **kw): pass
sys.modules["schema"].Schema = FakeSchema
sys.modules["schema"].Optional = lambda x: x
sys.modules["strict_config_parser"].strict_config_parser = types.SimpleNamespace(parse_config_files=lambda **kw: {})
sys.modules["sanitize_string.sanitize_string_lib"].sanitize_string = lambda s: "".join(c if 0x20 <= ord(c) <= 0x7e or c == "\n" else "?" for c in s)
sys.modules["guimessages.check_display"].exit_if_no_gui = lambda: None

class SignalInstance:
    def __init__(self): self._slots = []
    def connect(self, fn): self._slots.append(fn)
    def disconnect(self): self._slots.clear()
    def emit(self, *a):
        for fn in list(self._slots): fn(*a)

class pyqtSignal:
    def __init__(self, *a): pass
    def __set_name__(self, owner, name): self._name = "_sig_" + name
    def __get__(self, obj, objtype=None):
        if obj is None: return self
        if not hasattr(obj, self._name): setattr(obj, self._name, SignalInstance())
        return getattr(obj, self._name)

class QObject:
    def __init__(self, parent=None): self._parent = parent
    def setParent(self, p): self._parent = p
    def deleteLater(self): pass

class QTimer(QObject):
    timeout = pyqtSignal()
    def setSingleShot(self, v): pass
    def start(self, ms): self.started = ms
    def stop(self): self.stopped = True

class Qt:
    class TextFormat:
        PlainText = "PlainText"
    AlignRight = 1; AlignTop = 2; LinksAccessibleByMouse = 4; TextSelectableByMouse = 8

class QLocalSocket(QObject):
    ConnectedState = 3
    UnconnectedState = 0
    readyRead = pyqtSignal()
    disconnected = pyqtSignal()
    def __init__(self):
        super().__init__()
        self._state = self.ConnectedState
        self._rx = b""
        self.tx = b""
    def state(self): return self._state
    def feed(self, data: bytes):
        self._rx += data
        self.readyRead.emit()
    def readAll(self):
        b = self._rx; self._rx = b""
        return types.SimpleNamespace(data=lambda: b)
    def write(self, data: bytes):
        self.tx += data
        return len(data)
    def disconnectFromServer(self):
        self._state = self.UnconnectedState

class QLocalServer(QObject):
    newConnection = pyqtSignal()
    class SocketOption: UserAccessOption = 1

sys.modules["PyQt5.QtCore"].pyqtSignal = pyqtSignal
sys.modules["PyQt5.QtCore"].Qt = Qt
sys.modules["PyQt5.QtCore"].QObject = QObject
sys.modules["PyQt5.QtCore"].QTimer = QTimer
for cls in ("QIcon", "QCursor"):
    setattr(sys.modules["PyQt5.QtGui"], cls, type(cls, (), {"__init__": lambda self, *a, **kw: None}))
for cls in ("QMenu", "QAction", "QSystemTrayIcon", "QApplication", "QDialog", "QWidget", "QLabel", "QPushButton", "QGridLayout"):
    setattr(sys.modules["PyQt5.QtWidgets"], cls, type(cls, (QObject,), {"__init__": lambda self, *a, **kw: QObject.__init__(self)}))
sys.modules["PyQt5.QtNetwork"].QLocalSocket = QLocalSocket
sys.modules["PyQt5.QtNetwork"].QLocalServer = QLocalServer
sys.modules["PyQt5.QtWidgets"].QSystemTrayIcon.ActivationReason = types.SimpleNamespace(Trigger=1, Context=2)

from sdwdate_gui import sdwdate_gui_shared as shared
from sdwdate_gui import sdwdate_gui_server as srv

srv.running_in_qubes_os = lambda: True

def frame(msg: bytes) -> bytes:
    return len(msg).to_bytes(2, "big") + msg

results = {}

s1 = QLocalSocket()
c1 = srv.SdwdateGuiClient(s1)
s1.feed(b"sdwdate-gui.Connect anon-whonix\x00" + frame(b"set_sdwdate_status success ok\\040line1\\012line2"))
results["valid_qrexec_header_and_status"] = {
    "client_name": c1.client_name,
    "client_name_set": c1.client_name_set,
    "kicked": c1.kick_in_progress,
    "sdwdate_status": c1.sdwdate_status.name,
    "sdwdate_msg": c1.sdwdate_msg,
}

s2 = QLocalSocket()
c2 = srv.SdwdateGuiClient(s2)
s2.feed(b"sdwdate-gui.Connect+extra-arg anon-whonix\x00" + frame(b"set_client_name sys-whonix"))
results["impersonation_after_header"] = {
    "client_name": c2.client_name,
    "kicked": c2.kick_in_progress,
    "sock_state": s2.state(),
    "suppress_sent": b"suppress_client_reconnect" in s2.tx,
}

tray = object.__new__(srv.SdwdateTrayIcon)
tray.client_list = []
tray.menu = types.SimpleNamespace(isVisible=lambda: False)
tray.regen_menu = lambda: None
tray.set_tray_icon = lambda: None
tray.msg_window = None
sa = QLocalSocket(); ca = srv.SdwdateGuiClient(sa)
sb = QLocalSocket(); cb = srv.SdwdateGuiClient(sb)
tray.accept_client(ca)
tray.accept_client(cb)
sa.feed(b"sdwdate-gui.Connect anon-whonix\x00")
sb.feed(b"sdwdate-gui.Connect anon-whonix\x00")
results["duplicate_kicks_old_under_qubes"] = {
    "old_kicked": ca.kick_in_progress,
    "new_kicked": cb.kick_in_progress,
    "active_clients": [c.client_name for c in tray.client_list],
}

octal_res = {}
for esc in (b"\\000", b"\\015", b"\\033", b"\\177", b"\\999", b"\\012", b"\\040"):
    sx = QLocalSocket(); cx = srv.SdwdateGuiClient(sx)
    sx.feed(b"sdwdate-gui.Connect anon-whonix\x00" + frame(b"set_sdwdate_status error a" + esc + b"b"))
    octal_res[esc.decode()] = {"kicked": cx.kick_in_progress, "msg": cx.sdwdate_msg}
results["octal_escape_filtering"] = octal_res

s5 = QLocalSocket(); c5 = srv.SdwdateGuiClient(s5)
s5.feed(b"sdwdate-gui.Connect+" + b"A" * 4100 + b" anon-whonix\x00")
results["oversized_header_kicked"] = c5.kick_in_progress

s6 = QLocalSocket(); c6 = srv.SdwdateGuiClient(s6)
s6.feed(b"sdwdate-gui.Connect anon-whonix\x00" + (4097).to_bytes(2, "big") + b"A" * 4097)
s7 = QLocalSocket(); c7 = srv.SdwdateGuiClient(s7)
s7.feed(b"sdwdate-gui.Connect anon-whonix\x00" + frame(b"set_tor_status running\x07"))
results["oversized_frame_kicked"] = c6.kick_in_progress
results["non_printable_kicked"] = c7.kick_in_progress

print(json.dumps(results, indent=2))
