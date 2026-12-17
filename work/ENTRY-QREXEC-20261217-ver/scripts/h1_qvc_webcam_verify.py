#!/usr/bin/env python3
"""Independent verification harness for L1 (qubes-video-companion sender/webcam.py + core3ext name_re)."""
import atexit, builtins, importlib, json, os, re, shutil, sys, tempfile, types

SENDER = "/srv/qubes-lab/repos/qubes-video-companion/sender"
CORE3EXT = "/srv/qubes-lab/repos/qubes-video-companion/core3ext/qvc/__init__.py"

with open(CORE3EXT, "r", encoding="utf-8") as f:
    src = f.read()
m = re.search(r'^name_re\s*=\s*re\.compile\((r"[^"]+")\)', src, re.M)
assert m, "name_re not found"
name_re = re.compile(eval(m.group(1)))

arg = sys.argv[1] if len(sys.argv) > 1 else ""
tmp = tempfile.mkdtemp(prefix="ver-qvc-")
events = []

class FakeQDB:
    def write(self, k, v):
        events.append(("qdb.write", k, v))
    def read(self, k):
        return b"sys-usb" if k == "/name" else None

qdb_mod = types.ModuleType("qubesdb")
qdb_mod.QubesDB = FakeQDB
sys.modules["qubesdb"] = qdb_mod

class FakeService:
    @classmethod
    def main(cls, self):
        self.record_connect_state("work-test")

svc_mod = types.ModuleType("service")
svc_mod.Service = FakeService
sys.modules["service"] = svc_mod

real_open = builtins.open
real_unlink = os.unlink

def redirect_open(path, *a, **kw):
    s = str(path)
    if s.startswith("/run/qubes/"):
        events.append(("open", s))
        path = os.path.join(tmp, os.path.basename(s))
    return real_open(path, *a, **kw)

def redirect_unlink(path, *a, **kw):
    s = str(path)
    if s.startswith("/run/qubes/"):
        events.append(("unlink", s))
        path = os.path.join(tmp, os.path.basename(s))
    return real_unlink(path, *a, **kw)

builtins.open = redirect_open
os.unlink = redirect_unlink
atexit.register(lambda: (setattr(os, "unlink", real_unlink), shutil.rmtree(tmp, ignore_errors=True)))

sys.path.insert(0, SENDER)
webcam = importlib.import_module("webcam")
w = webcam.Webcam(untrusted_arg=arg)
print(json.dumps({
    "arg": arg,
    "port_id": w.port_id,
    "pidfile": w.pidfile,
    "passes_dom0_name_re": bool(name_re.match(w.port_id)),
    "events": events,
}))
