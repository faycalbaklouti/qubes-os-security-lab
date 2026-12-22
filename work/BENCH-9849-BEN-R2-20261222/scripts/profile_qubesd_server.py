#!/usr/bin/env python3
import asyncio
import json
import sys
import time

import qubes.api
import qubes.api.admin
import qubes.app
import qubes.tools.qubesd

LOG_PATH = sys.argv[1]
LOG_FH = open(LOG_PATH, "w", buffering=1)


def emit(rec):
    LOG_FH.write(json.dumps(rec) + "\n")


orig_decode = qubes.api.decode_vm


def traced_decode(untrusted_input, domains):
    t0 = time.monotonic()
    res = orig_decode(untrusted_input, domains)
    dur_ms = (time.monotonic() - t0) * 1000.0
    emit({
        "kind": "decode_vm",
        "target": untrusted_input.decode("ascii", "replace"),
        "dur_ms": round(dur_ms, 4),
    })
    return res


qubes.api.decode_vm = traced_decode

orig_init = qubes.api.admin.QubesAdminAPI.__init__


def traced_init(self, app, src, method_name, dest, arg, send_event=None):
    t0 = time.monotonic()
    orig_init(self, app, src, method_name, dest, arg, send_event=send_event)
    self._bench_init_ms = (time.monotonic() - t0) * 1000.0


qubes.api.admin.QubesAdminAPI.__init__ = traced_init

orig_execute = qubes.api.admin.QubesAdminAPI.execute


def traced_execute(self, *, untrusted_payload):
    method = self.method
    dest = getattr(self.dest, "name", str(self.dest))
    arg = getattr(self, "arg", "")
    init_ms = getattr(self, "_bench_init_ms", 0.0)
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
            "init_ms": round(init_ms, 4),
            "exec_wall_ms": round((t1 - t0) * 1000.0, 4),
            "exec_cpu_ms": round((c1 - c0) * 1000.0, 4),
            "err": err,
        })

    fut.add_done_callback(_done)
    return fut


qubes.api.admin.QubesAdminAPI.execute = traced_execute

qubes.tools.qubesd.main(sys.argv[2:])
