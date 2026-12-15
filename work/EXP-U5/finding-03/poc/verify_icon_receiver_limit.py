#!/usr/bin/env python3
"""Defensive boundary-validation harness for EXP-U5 finding-03:
Verifies per-domain concurrent connection cap (MAX_CONNECTIONS_PER_DOMAIN = 2)
on shipped R4.3.2 window-icon-updater/icon-receiver (release4.3 v4.3.20)
before and after cherry-picking commit 7ca6dd713b5a over a real AF_UNIX socket."""

import os
import subprocess
import sys
import tempfile

BASE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
REPO_GUI = os.path.join(BASE, "src", "qubes-gui-daemon-main")


def run_icon_receiver_check(icon_receiver_code, label):
    runner = """
import asyncio, importlib.machinery, importlib.util, logging, os, sys, tempfile, types

# Provide lightweight stubs for XCB and qubesadmin so real IconReceiver.handle_clients()
# runs its exact AF_UNIX server and qrexec header/connection-tracking code path safely
stub_img = types.ModuleType("qubesimgconverter")
stub_img.ICON_MAXSIZE = 2048
class DummyImage:
    width = 1
    height = 1
    data = b"\\x00\\x00\\x00\\xff"
    def tint(self, color):
        return self
    @classmethod
    async def get_from_stream_async(cls, reader, max_w, max_h):
        hdr = await reader.readline()
        w, h = [int(x) for x in hdr.split()]
        data = await reader.readexactly(w * h * 4)
        inst = cls()
        inst.width, inst.height, inst.data = w, h, data
        return inst
stub_img.Image = DummyImage
sys.modules["qubesimgconverter"] = stub_img

for mname in ("numpy", "xcffib", "xcffib.xproto", "qubesadmin", "qubesadmin.exc"):
    sys.modules[mname] = types.ModuleType(mname)
sys.modules["qubesadmin"].Qubes = object
sys.modules["qubesadmin.exc"].QubesException = Exception

loader = importlib.machinery.SourceFileLoader("icon_receiver_mod", sys.argv[1])
spec = importlib.util.spec_from_loader("icon_receiver_mod", loader)
mod = importlib.util.module_from_spec(spec)
loader.exec_module(mod)

logging.basicConfig(stream=sys.stdout, level=logging.WARNING, format="LOG:%(levelname)s:%(message)s")

async def test():
    # Bypass __init__ X11 socket connect, initialize exact runtime state used by handle_client
    rcvd = mod.IconReceiver.__new__(mod.IconReceiver)
    rcvd.remote2local_window_map = {}
    rcvd.local2remote_window_map = {}
    rcvd.icon_cache = []
    rcvd.conn = types.SimpleNamespace(poll_for_event=lambda: None)
    rcvd.refresh_windows_mapping = lambda: None
    if hasattr(mod, "MAX_CONNECTIONS_PER_DOMAIN"):
        rcvd.connections = {}
        rcvd.refused = set()
    rcvd.get_color = lambda domain: "0xcc0000"
    rcvd._convert_rgba_to_argb = staticmethod(lambda b: b)

    with tempfile.TemporaryDirectory() as td:
        sock = os.path.join(td, "icon-receiver.sock")
        srv_task = asyncio.create_task(rcvd.handle_clients(socket_path=sock))
        for _ in range(50):
            if os.path.exists(sock):
                break
            await asyncio.sleep(0.01)

        # Open 5 concurrent connections from untrusted-vm, each sending qrexec header + partial 16x16 icon
        conns = []
        active_from_a = 0
        for i in range(5):
            r, w = await asyncio.open_unix_connection(sock)
            w.write(b"qubes.WindowIconUpdater untrusted-vm\\0")
            w.write(b"100\\n16 16\\n" + b"\\0" * 16)  # unfinished icon stream held open
            await w.drain()
            await asyncio.sleep(0.03)
            # Check if server immediately closed this excess connection
            try:
                data = await asyncio.wait_for(r.read(1), timeout=0.03)
                closed = (data == b"")
            except asyncio.TimeoutError:
                closed = False
            if not closed:
                active_from_a += 1
            conns.append((r, w, closed))

        # Verify another domain (work-vm) can still connect and cache a complete 1x1 icon
        r_b, w_b = await asyncio.open_unix_connection(sock)
        w_b.write(b"qubes.WindowIconUpdater work-vm\\0")
        w_b.write(b"42\\n1 1\\n\\x11\\x22\\x33\\xff")
        await w_b.drain()
        await asyncio.sleep(0.03)
        work_cached = any(k[0] == "work-vm" for k, _ in rcvd.icon_cache)
        w_b.close()
        await w_b.wait_closed()

        # Close all untrusted-vm connections and verify slot recovery
        for _, w, _ in conns:
            w.close()
            try:
                await w.wait_closed()
            except Exception:
                pass
        await asyncio.sleep(0.03)

        r_re, w_re = await asyncio.open_unix_connection(sock)
        w_re.write(b"qubes.WindowIconUpdater untrusted-vm\\0")
        w_re.write(b"99\\n1 1\\n\\x11\\x22\\x33\\xff")
        await w_re.drain()
        await asyncio.sleep(0.03)
        recovered = any(k == ("untrusted-vm", 99) for k, _ in rcvd.icon_cache)
        w_re.close()
        await w_re.wait_closed()

        srv_task.cancel()
        print(f"active_concurrent_from_untrusted_vm={active_from_a}/5 work_vm_ok={work_cached} reconnect_after_close_ok={recovered}")

asyncio.run(test())
"""
    with tempfile.TemporaryDirectory() as td:
        ir_file = os.path.join(td, "icon_receiver.py")
        open(ir_file, "w").write(icon_receiver_code)
        res = subprocess.run([sys.executable, "-c", runner, ir_file], capture_output=True, text=True, check=True)
        print(f"=== {label} ===")
        print((res.stdout + res.stderr).strip())


def main():
    before_code = subprocess.check_output(
        ["git", "-C", REPO_GUI, "show", "origin/release4.3:window-icon-updater/icon-receiver"],
        text=True,
    )
    after_code = subprocess.check_output(
        ["git", "-C", REPO_GUI, "show", "exp-u5-icon-r43:window-icon-updater/icon-receiver"],
        text=True,
    )
    run_icon_receiver_check(before_code, "BEFORE (shipped release4.3 v4.3.20)")
    run_icon_receiver_check(after_code, "AFTER (release4.3 + cherry-pick 7ca6dd713b5a)")


if __name__ == "__main__":
    main()
