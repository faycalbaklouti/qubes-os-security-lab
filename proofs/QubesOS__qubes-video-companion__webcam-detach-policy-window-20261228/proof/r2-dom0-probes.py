#!/usr/bin/python3
"""Probes for the dom0 extension: the races a cross-family review reproduced.

usage: r2-dom0-probes.py TREE      (run inside "unshare -m" with a tmpfs on /run/qubes)

Real: the extension code of TREE, the qubes modules, /run/qubes/policy.d, asyncio
subprocesses, real timing (sleeps inside the fake detach, a 0.3 s attach timeout).
Faked: the VM objects, QubesDB and what qvc.WebcamAttach does (a python child).
Each probe prints what happened; "expected" is what the fixed code must do.
"""
import asyncio
import os
import signal
import subprocess
import sys
import time
import types
import warnings
from unittest import mock

tree = sys.argv[1]
REPOS = "/work/repos"
sys.path[0:0] = [tree + "/core3ext", REPOS + "/qubes-core-admin",
                 REPOS + "/qubes-core-qrexec"]
warnings.simplefilter("error")
import qvc

POLICY_DIR = "/run/qubes/policy.d"
CONNECTED = "/webcam-devices/dev-video0/connected-to"
HANG = "import time; time.sleep(60)"
NOISY = ("import sys, time; sys.stdout.write('x' * 300000); sys.stdout.flush();"
         " time.sleep(60)")
NO_STDIN = "import os, time; os.close(0); time.sleep(60)"
os.makedirs(POLICY_DIR, exist_ok=True)


class Domains(dict):
    def __iter__(self):
        return iter(self.values())


def policies():
    return sorted(os.listdir(POLICY_DIR))


class Lab:
    """A sender qube with a camera and receiver qubes, as the unit tests build them"""

    def __init__(self):
        self.qdb, self.procs, self.tasks, self.streaming = {}, [], [], False
        self.gate = asyncio.Event()
        self.gate.set()
        self.entered = asyncio.Event()
        self.code = HANG
        self.detach_calls = 0
        self.backend = mock.MagicMock(uuid="2222", qid=2)
        self.backend.name = "sys-usb"
        self.backend.untrusted_qdb.read = self.qdb.get
        self.backend.run_service_for_stdio = mock.AsyncMock(side_effect=self.detach)
        self.fronts = {}
        for name, uuid, qid in (("work", "1111", 3), ("work2", "3333", 4)):
            front = mock.MagicMock(uuid=uuid, qid=qid, run_service=self.run_service)
            front.name = name
            self.fronts[name] = front
        self.backend.app = mock.MagicMock(domains=Domains(
            {"sys-usb": self.backend, **self.fronts}))
        for front in self.fronts.values():
            front.app = self.backend.app
        self.device = qvc.WebcamDevice(qvc.Port(self.backend, "dev-video0", "webcam"))
        self.backend.devices = {"webcam": [self.device]}
        self.ext = qvc.WebcamDeviceExtension()

    async def detach(self, *_args, **_kwargs):
        self.detach_calls += 1
        await asyncio.sleep(0.15)  # a real qrexec round trip takes this long
        self.qdb[CONNECTED] = b""

    async def run_service(self, service, user, **kwargs):
        self.entered.set()
        await self.gate.wait()
        proc = await asyncio.create_subprocess_exec(
            sys.executable, "-c", self.code, **kwargs)
        self.procs.append(proc)
        if self.streaming:
            self.qdb[CONNECTED] = b"work"
        return proc

    def attach(self, front="work"):
        task = asyncio.ensure_future(self.ext.on_device_pre_attach_webcam(
            self.fronts[front], "device-pre-attach:webcam", self.device, {}))
        self.tasks.append(task)
        return task

    async def running(self, attach):
        """Wait until the call is started (or the attach ended)"""
        for _ in range(100):
            if self.procs or attach.done():
                break
            await asyncio.sleep(0.02)

    @staticmethod
    async def wait(*tasks, seconds=3):
        await asyncio.wait(set(tasks), timeout=seconds)
        for task in tasks:
            if task.done() and not task.cancelled():
                task.exception()

    async def settle(self, attach, seconds=3):
        await self.wait(attach, seconds=seconds)
        if not attach.done():
            return "still waiting after %ds" % seconds
        exc = attach.exception()
        return type(exc).__name__ + ": " + str(exc).strip()[:48] if exc else "ok"

    async def shutdown(self, vm):
        vm.is_running.return_value = False
        with mock.patch.object(qvc.utils, "device_list_change"):
            await self.ext.on_domain_shutdown(vm, "domain-shutdown")

    def cache(self):
        value = self.ext.devices_cache["sys-usb"].get("dev-video0")
        return value.name if value else None

    async def cleanup(self):
        for proc in self.procs:
            if proc.returncode is None:
                proc.kill()
            await proc.wait()
        await self.wait(*self.tasks, seconds=2)
        for name in policies():
            os.unlink(os.path.join(POLICY_DIR, name))


def report(name, expected, **facts):
    ok = all(facts[key] == value for key, value in expected.items())
    print("%-4s %s" % ("OK" if ok else "BAD", name))
    for key, value in facts.items():
        want = "" if key not in expected else (
            "" if expected[key] == value else "   <- expected %r" % (expected[key],))
        print("       %-34s %s%s" % (key, value, want))


async def p1_two_frontends():
    lab = Lab()
    first = lab.attach("work")
    await lab.running(first)
    second = lab.attach("work2")
    result = await lab.settle(second, 2)
    files, cache = len(policies()), lab.cache()
    first.cancel()
    await lab.wait(first)
    await lab.cleanup()
    report("D1 second qube attaches the same camera while the first is pending",
           {"second attach refused": True, "policy files": 1, "devices_cache": "work"},
           **{"second attach refused": result.startswith("DeviceAlreadyAttached"),
              "second attach": result, "policy files": files, "devices_cache": cache})


async def p2_shutdown_while_starting():
    lab = Lab()
    lab.gate.clear()
    attach = lab.attach()
    await asyncio.wait_for(lab.entered.wait(), 3)
    await lab.shutdown(lab.fronts["work"])
    before = len(policies())
    lab.gate.set()
    await lab.running(attach)
    result = await lab.settle(attach)
    killed = lab.procs[0].returncode if lab.procs else None
    await lab.cleanup()
    report("D2 receiver shuts down while qvc.WebcamAttach is being started",
           {"policy files at shutdown": 0, "attach": "QubesException: Device attach failed:", "call exit code": -9},
           **{"policy files at shutdown": before, "attach": result[:37], "call exit code": killed})


async def p3_detach_during_attach():
    lab = Lab()
    lab.streaming = True
    attach = lab.attach()
    await lab.running(attach)
    detach = asyncio.ensure_future(lab.ext.on_device_detach_webcam(
        lab.fronts["work"], "device-pre-detach:webcam", lab.device.port))
    await lab.wait(attach, detach)
    await lab.cleanup()
    report("D3 detach while the stream runs but qvc.WebcamAttach has not returned",
           {"qvc.WebcamDetach runs": 1, "detach": "ok"},
           **{"qvc.WebcamDetach runs": lab.detach_calls,
              "detach": "ok" if detach.done() and not detach.exception() else "failed or pending"})


async def p4_receiver_shutdown_cache():
    lab = Lab()
    lab.streaming = True
    attach = lab.attach()
    await lab.running(attach)
    await lab.shutdown(lab.fronts["work"])
    await lab.settle(attach)
    cache = lab.cache()
    await lab.cleanup()
    report("D4 receiver shuts down while its stream shows as connected",
           {"devices_cache": None}, **{"devices_cache": cache})


async def p5_noisy_calls():
    rows = {}
    for label, code, ending in (("300 KB on stdout", NOISY, "timeout"),
                                ("stdin closed early", NO_STDIN, "timeout"),
                                ("cancelled from outside", HANG, "cancel")):
        lab = Lab()
        lab.code = code
        with mock.patch.object(qvc, "ATTACH_TIMEOUT", 0.3):
            attach = lab.attach()
            await lab.running(attach)
            if ending == "cancel":
                await asyncio.sleep(0.1)
                attach.cancel()
            await lab.wait(attach)
        rows[label] = "exit %s, policy files %d, pending %d" % (
            lab.procs[0].returncode, len(policies()), len(lab.ext.pending_attaches))
        await lab.cleanup()
    report("D5 timeouts and cancels with noisy or odd calls, python -W error",
           {key: "exit -9, policy files 0, pending 0" for key in rows}, **rows)


async def p6_policy_at_return():
    lab = Lab()
    attach = lab.attach()
    await lab.running(attach)
    await lab.shutdown(lab.backend)
    left = len(policies())
    await lab.settle(attach)
    await lab.cleanup()
    report("D6 sender qube shuts down: rule on disk when the handler returns",
           {"policy files": 0}, **{"policy files": left})


async def p7_double_abort():
    lab = Lab()
    lab.streaming = True
    attach = lab.attach()
    await lab.running(attach)
    detach = asyncio.ensure_future(lab.ext.on_device_detach_webcam(
        lab.fronts["work"], "device-pre-detach:webcam", lab.device.port))
    await lab.shutdown(lab.fronts["work"])
    await lab.wait(attach, detach)
    await lab.cleanup()
    report("X1 detach and receiver shutdown together",
           {"attach ended": True, "policy files": 0, "pending": 0},
           **{"attach ended": attach.done(), "policy files": len(policies()),
              "pending": len(lab.ext.pending_attaches)})


async def main():
    print("tree %s, python %s" % (tree, sys.version.split()[0]))
    for probe in (p1_two_frontends, p2_shutdown_while_starting,
                  p3_detach_during_attach, p4_receiver_shutdown_cache,
                  p5_noisy_calls, p6_policy_at_return, p7_double_abort):
        try:
            await asyncio.wait_for(probe(), 30)
        except Exception as exc:  # a probe on old code may end in an error
            print("BAD  %s: %s: %s" % (probe.__name__, type(exc).__name__, exc))


asyncio.run(main())
