#!/usr/bin/python3
import asyncio
import functools
import json
import sys
import time
import libvirt
import qubes.api
import qubes.api.admin
import qubes.ext.block
import qubes.tools.qubesd

LOG_PATH = sys.argv[1]
LOG_FH = open(LOG_PATH, "w", buffering=1)


def emit(rec):
    LOG_FH.write(json.dumps(rec) + "\n")


orig_execute = qubes.api.admin.QubesAdminAPI.execute


def traced_execute(self, *, untrusted_payload):
    method = self.method
    dest = getattr(self.dest, "name", str(self.dest))
    arg = getattr(self, "arg", "")
    t0 = time.monotonic()
    c0 = time.process_time()
    fut = orig_execute(self, untrusted_payload=untrusted_payload)

    def _done(f):
        t1 = time.monotonic()
        c1 = time.process_time()
        err = None
        if not f.cancelled():
            exc = f.exception()
            if exc is not None:
                err = type(exc).__name__
        emit({
            "kind": "rpc",
            "method": method,
            "dest": dest,
            "arg": arg,
            "t0": t0,
            "t1": t1,
            "wall_ms": round((t1 - t0) * 1000.0, 2),
            "cpu_ms": round((c1 - c0) * 1000.0, 2),
            "err": err,
        })

    fut.add_done_callback(_done)
    return fut


qubes.api.admin.QubesAdminAPI.execute = traced_execute


def wrap_libvirt_method(name):
    orig = getattr(libvirt.virDomain, name)

    @functools.wraps(orig)
    def wrapped(self, *args, **kwargs):
        t0 = time.monotonic()
        try:
            res = orig(self, *args, **kwargs)
            return res
        finally:
            t1 = time.monotonic()
            try:
                dname = self.name()
            except Exception:
                dname = "?"
            emit({
                "kind": "libvirt",
                "fn": name,
                "vm": dname,
                "t0": t0,
                "t1": t1,
                "ms": round((t1 - t0) * 1000.0, 2),
            })

    setattr(libvirt.virDomain, name, wrapped)


for _m in ("XMLDesc", "attachDevice", "detachDevice"):
    wrap_libvirt_method(_m)


def wrap_block_method(name):
    raw = qubes.ext.block.BlockDeviceExtension.__dict__[name]
    is_static = isinstance(raw, staticmethod)
    orig = raw.__func__ if is_static else raw

    @functools.wraps(orig)
    def wrapped(*args, **kwargs):
        t0 = time.monotonic()
        res = orig(*args, **kwargs)
        t1 = time.monotonic()
        emit({
            "kind": "block_ext",
            "fn": name,
            "t0": t0,
            "t1": t1,
            "ms": round((t1 - t0) * 1000.0, 2),
        })
        return res

    setattr(
        qubes.ext.block.BlockDeviceExtension,
        name,
        staticmethod(wrapped) if is_static else wrapped,
    )


for _m in (
    "get_device_attachments",
    "on_qdb_change",
    "on_device_pre_attached_block",
    "on_device_pre_detached_block",
):
    wrap_block_method(_m)


async def heartbeat_loop():
    last = time.monotonic()
    while True:
        await asyncio.sleep(0.01)
        now = time.monotonic()
        gap_ms = (now - last) * 1000.0
        if gap_ms >= 50.0:
            emit({
                "kind": "loop_stall",
                "t0": last,
                "t1": now,
                "stall_ms": round(gap_ms, 2),
            })
        last = now


orig_create_servers = qubes.api.create_servers


async def traced_create_servers(*args, **kwargs):
    servers = await orig_create_servers(*args, **kwargs)
    asyncio.get_event_loop().create_task(heartbeat_loop())
    return servers


qubes.api.create_servers = traced_create_servers

qubes.tools.qubesd.main(sys.argv[2:])
