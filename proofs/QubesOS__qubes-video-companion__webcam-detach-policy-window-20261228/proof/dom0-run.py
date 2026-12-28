#!/usr/bin/python3
"""Drive the real qvc extension against a receiver whose qvc.WebcamAttach never returns.

usage: dom0-run.py TREE OBSERVE_SECONDS     (run inside "unshare -m" with a tmpfs on /run/qubes)
Real: qubes.ext, qubes.device_protocol, the extension's code, allow_qrexec_call writing
/run/qubes/policy.d, QubesVM.run_service_for_stdio, asyncio subprocesses.
Faked: the VM objects and QubesDB.
"""
import asyncio, os, subprocess, sys, time, types
from unittest import mock

tree, observe = sys.argv[1], float(sys.argv[2])
REPOS = "/work/repos"
sys.path[0:0] = [tree + "/core3ext", REPOS + "/qubes-core-admin", REPOS + "/qubes-core-qrexec"]
import qvc
from qubes.vm.qubesvm import QubesVM

POLICY_DIR = "/run/qubes/policy.d"


class QDB:
    data = {}

    def read(self, key):
        return self.data.get(key)

    def list(self, prefix):
        return [k for k in self.data if k.startswith(prefix)]


class Domains(dict):
    def __iter__(self):
        return iter(self.values())


def policy_files():
    return sorted(os.listdir(POLICY_DIR))


async def main():
    procs = []

    async def run_service(service, user=None, **kwargs):
        # what the receiver does: keep qvc.WebcamAttach running forever
        p = await asyncio.create_subprocess_exec(
            sys.executable, "-c", "import time; time.sleep(600)", **kwargs)
        procs.append(p)
        return p

    backend = types.SimpleNamespace(
        name="sys-usb", uuid="22222222-2222-2222-2222-222222222222", qid=2,
        is_running=lambda: True, untrusted_qdb=QDB(),
        log=types.SimpleNamespace(warning=print),
        run_service_for_stdio=mock.AsyncMock())
    front = types.SimpleNamespace(
        name="work", uuid="11111111-1111-1111-1111-111111111111", qid=3,
        is_running=lambda: True,
        features=types.SimpleNamespace(check_with_template=lambda k, d: True),
        run_service=run_service)
    front.run_service_for_stdio = types.MethodType(QubesVM.run_service_for_stdio, front)
    backend.app = front.app = types.SimpleNamespace(domains=Domains(a=backend, b=front))
    dev = qvc.WebcamDevice(qvc.Port(backend, "dev-video0", "webcam"))
    backend.devices = {"webcam": [dev]}

    ext = qvc.WebcamDeviceExtension()
    start = time.monotonic()
    task = asyncio.ensure_future(ext.on_device_pre_attach_webcam(
        front, "device-pre-attach:webcam", dev, {}))
    await asyncio.sleep(1)
    print("t=%4.1fs attach pending=%s, policy files: %s" % (
        time.monotonic() - start, not task.done(), policy_files()))
    with open(os.path.join(POLICY_DIR, policy_files()[0])) as f:
        print("          rule: %s" % f.read().strip())
    if observe < 20:  # base: just look for a while, then give up
        await asyncio.sleep(observe)
        print("t=%4.1fs attach pending=%s, policy files: %s, qvc.WebcamAttach alive=%s" % (
            time.monotonic() - start, not task.done(), policy_files(),
            procs[0].returncode is None))
        task.cancel()
        try:
            await task
        except asyncio.CancelledError:
            pass
        print("after cancelling the attach: policy files: %s, qvc.WebcamAttach alive=%s" % (
            policy_files(), procs[0].returncode is None))
        procs[0].kill()
        await procs[0].wait()
        return
    try:
        await asyncio.wait_for(task, observe)
    except Exception as e:
        print("t=%4.1fs attach failed: %s: %s" % (time.monotonic() - start, type(e).__name__, e))
    print("          policy files: %s, qvc.WebcamAttach returncode=%s, pending_attaches=%s, cache=%s" % (
        policy_files(), procs[0].returncode, ext.pending_attaches, dict(ext.devices_cache["sys-usb"])))


asyncio.run(main())
