#!/usr/bin/env python3
"""Harness for qubes-video-companion sender/webcam.py argument handling.
Runs the real shipped webcam.py; only the GStreamer service base class and the
QubesDB binding are stubbed, and writes under /run/qubes are redirected into a
temp dir so nothing on this host is touched."""
import builtins, os, sys, tempfile, types, subprocess, json
SENDER = "/srv/qubes-lab/repos/qubes-video-companion/sender"
tmp = tempfile.mkdtemp(prefix="qvc-harness-")
log = []
class QubesDB:
    def write(self, k, v): log.append(("qdb.write", k, v))
    def read(self, k): return b"sys-usb" if k == "/name" else None
qdbmod = types.ModuleType("qubesdb"); qdbmod.QubesDB = QubesDB
sys.modules["qubesdb"] = qdbmod
class Service:
    @classmethod
    def main(cls, self):
        # what Service.main does before streaming: name checks, then record state
        self.record_connect_state("work-test")
svcmod = types.ModuleType("service"); svcmod.Service = Service
sys.modules["service"] = svcmod
real_open = builtins.open
def fake_open(path, *a, **kw):
    if str(path).startswith("/run/qubes/"):
        log.append(("open", str(path)))
        path = os.path.join(tmp, os.path.basename(str(path)))
    return real_open(path, *a, **kw)
builtins.open = fake_open
real_unlink = os.unlink
def fake_unlink(p):
    log.append(("unlink", str(p)))
    if str(p).startswith("/run/qubes/"):
        p = os.path.join(tmp, os.path.basename(str(p)))
    return real_unlink(p)
os.unlink = fake_unlink
sys.path.insert(0, SENDER)
import importlib
webcam = importlib.import_module("webcam")
arg = sys.argv[1] if len(sys.argv) > 1 else ""
w = webcam.Webcam(untrusted_arg=arg)
print(json.dumps({"arg": arg, "port_id": w.port_id, "pidfile": w.pidfile, "events": log}))

