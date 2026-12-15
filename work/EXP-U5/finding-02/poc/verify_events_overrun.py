#!/usr/bin/env python3
"""Defensive boundary-validation harness for EXP-U5 finding-02:
Verifies EventsDispatcher behavior over a real AF_UNIX qubesd socket when
qubesd serializes a 24-entry features-request event (> 64 KiB) followed by
a normal domain-start event, before and after the qubesadmin.events fix
(and before/after QubesMgmtEventsDispatcher internal-event filtering)."""

import asyncio
import importlib.util
import os
import shutil
import subprocess
import sys
import tempfile

BASE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
REPO_CLIENT = os.path.join(BASE, "src", "qubes-core-admin-client")
REPO_ADMIN = os.path.join(BASE, "src", "qubes-core-admin")


def export_tree(repo, ref, dst):
    os.makedirs(dst, exist_ok=True)
    p1 = subprocess.Popen(["git", "-C", repo, "archive", ref], stdout=subprocess.PIPE)
    subprocess.run(["tar", "-x", "-C", dst], stdin=p1.stdout, check=True)
    p1.wait()


async def run_unix_socket_check(qubesadmin_dir):
    # Run in isolated child process so module imports are completely clean
    code = """
import asyncio, os, sys, tempfile
sys.path.insert(0, sys.argv[1])
import qubesadmin.config
import qubesadmin.events
from qubesadmin.tests import TestVMCollection, QubesTest

async def main():
    with tempfile.TemporaryDirectory() as td:
        sock_path = os.path.join(td, "qubesd.sock")
        qubesadmin.config.QUBESD_SOCKET = sock_path

        # Realistic 24-entry features-request dict (~72.7 KiB, well under 1024-key cap)
        features_dict = {f"supported-rpc.svc-{i:02d}": "A" * 3000 for i in range(24)}
        serialized_val = str(features_dict).encode("ascii")
        print(f"serialized_untrusted_features_bytes={len(serialized_val)}")

        async def fake_qubesd(reader, writer):
            req = await reader.read()
            # Send connection-established, >64 KiB features-request, then domain-start
            writer.write(b"1\\0\\0connection-established\\0\\0")
            writer.write(
                b"1\\0test-vm\\0features-request\\0untrusted_features\\0"
                + serialized_val + b"\\0\\0"
            )
            writer.write(b"1\\0test-vm\\0domain-start\\0start_guid\\0True\\0\\0")
            await writer.drain()
            writer.close()
            await writer.wait_closed()

        server = await asyncio.start_unix_server(fake_qubesd, sock_path)
        app = QubesTest()
        app.qubesd_connection_type = "socket"
        dispatcher = qubesadmin.events.EventsDispatcher(app)
        delivered = []
        dispatcher.add_handler("*", lambda subj, ev, **kw: delivered.append((ev, len(str(kw)))))

        try:
            await dispatcher.listen_for_events(reconnect=False)
            print(f"RESULT=CLEAN_EXIT events_delivered={[e[0] for e in delivered]}")
        except Exception as exc:
            print(f"RESULT=CRASH exc_type={type(exc).__name__} exc={exc}")
        finally:
            server.close()
            await server.wait_closed()

asyncio.run(main())
"""
    res = subprocess.run([sys.executable, "-c", code, qubesadmin_dir], capture_output=True, text=True)
    return res.stdout + res.stderr


def check_server_filter(admin_dir):
    code = """
import sys, types
sys.path.insert(0, sys.argv[1])
# Load QubesMgmtEventsDispatcher logic directly from qubes/api/admin.py AST/source
src = open(sys.argv[1] + "/qubes/api/admin.py").read()
block = src.split("class QubesMgmtEventsDispatcher:")[1].split("class QubesAdminAPI")[0]
ns = {"qubes": types.SimpleNamespace(api=types.SimpleNamespace(apply_filters=lambda items, f: items))}
exec("class QubesMgmtEventsDispatcher:" + block, ns)
sent = []
d = ns["QubesMgmtEventsDispatcher"]([], lambda subj, ev, **kw: sent.append(ev))
d.vm_handler("test-vm", "features-request", untrusted_features={"a": "1"})
d.vm_handler("test-vm", "domain-start", start_guid="True")
print(f"SERVER_FORWARDED_EVENTS={sent}")
"""
    res = subprocess.run([sys.executable, "-c", code, admin_dir], capture_output=True, text=True)
    return res.stdout + res.stderr


async def main():
    with tempfile.TemporaryDirectory() as td:
        for branch, patch_ref in [("release4.3", "exp-u5-events-release4.3"), ("main", "exp-u5-events-main")]:
            d_before = os.path.join(td, f"client_{branch}_before")
            d_after = os.path.join(td, f"client_{branch}_after")
            export_tree(REPO_CLIENT, f"origin/{branch}", d_before)
            export_tree(REPO_CLIENT, patch_ref, d_after)
            print(f"=== qubes-core-admin-client ({branch}) BEFORE ===")
            print((await run_unix_socket_check(d_before)).strip())
            print(f"=== qubes-core-admin-client ({branch}) AFTER ===")
            print((await run_unix_socket_check(d_after)).strip())

        for branch, patch_ref in [("release4.3", "exp-u5-admin-ev-release4.3"), ("main", "exp-u5-admin-ev-main")]:
            a_before = os.path.join(td, f"admin_{branch}_before")
            a_after = os.path.join(td, f"admin_{branch}_after")
            export_tree(REPO_ADMIN, f"origin/{branch}", a_before)
            export_tree(REPO_ADMIN, patch_ref, a_after)
            print(f"=== qubes-core-admin ({branch}) server filter BEFORE ===")
            print(check_server_filter(a_before).strip())
            print(f"=== qubes-core-admin ({branch}) server filter AFTER ===")
            print(check_server_filter(a_after).strip())


if __name__ == "__main__":
    asyncio.run(main())
